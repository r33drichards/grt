package auth

import (
	"context"
	_ "embed"
	"encoding/json"
	"goapi-template/config"
	"goapi-template/middlewares"
	"goapi-template/models"
	"log"
	"log/slog"
	"net/http"
	"time"

	"github.com/open-policy-agent/opa/rego"
)

//go:embed authz_adv.rego
var embeddedPolicy string

var authConfig *config.AuthConfiguration
var opaQuery *rego.PreparedEvalQuery

func Init(configValues *config.AuthConfiguration) {
	authConfig = configValues
	opaQuery = loadOpaQuery()
	// JWKS loading is now handled by OPA policy using http.send
}

type key int

const UserKey key = 1

func TokenAuthMiddleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		returnResult := "token_extracted"

		defer func() {
			elapsed := time.Since(start)
			slog.Debug("Auth middleware",
				"timeElapsed", elapsed,
				"result", returnResult,
				"traceId", r.Context().Value(middlewares.ContextKey("traceId")))
		}()

		token, err := extractToken(r)

		if err != nil {
			w.WriteHeader(http.StatusUnauthorized)
			w.Header().Set("Content-Type", "application/json")
			data := &models.ErrorResult{Errors: []string{"Auth token was not provided or is invalid"}}
			result, _ := json.Marshal(data)
			w.Write(result)
			returnResult = err.Error()
			return
		}

		// Token extraction successful - OPA will handle verification and authorization
		// Store token in context for OPA middleware
		newReq := r.WithContext(context.WithValue(r.Context(), ContextKey("token"), token))

		next.ServeHTTP(w, newReq)
	})
}

type ContextKey string

func OpaMiddleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		returnResult := "allowed"

		defer func() {
			elapsed := time.Since(start)
			slog.Debug("OPA middleware",
				"timeElapsed", elapsed,
				"result", returnResult,
				"traceId", r.Context().Value(middlewares.ContextKey("traceId")))
		}()

		// Get token from context (set by TokenAuthMiddleware)
		token, ok := r.Context().Value(ContextKey("token")).(string)
		if !ok {
			w.WriteHeader(http.StatusUnauthorized)
			w.Header().Set("Content-Type", "application/json")
			result, _ := json.Marshal(&models.ErrorResult{Errors: []string{"Auth token not found in context"}})
			w.Write(result)
			returnResult = "no_token_in_context"
			return
		}

		input := map[string]interface{}{
			"method": r.Method,
			"path":   r.RequestURI,
			"token":  token,
		}

		res, err := opaQuery.Eval(r.Context(), rego.EvalInput(input))
		if err != nil {
			w.WriteHeader(http.StatusInternalServerError)
			w.Header().Set("Content-Type", "application/json")
			data := &models.ErrorResult{Errors: []string{"Internal server error during authorization"}}
			result, _ := json.Marshal(data)
			w.Write(result)
			returnResult = err.Error()
			slog.Error("OPA evaluation error", "error", err)
			return
		}

		// Check if OPA allowed the request
		// The first expression is data.authz_adv.allow (boolean)
		var allowed bool
		if len(res) > 0 && len(res[0].Expressions) > 0 {
			if allowVal, ok := res[0].Expressions[0].Value.(bool); ok {
				allowed = allowVal
			}
		}

		if !allowed {
			// Log the OPA result for debugging
			slog.Warn("OPA denied request",
				"path", r.RequestURI,
				"method", r.Method,
				"allowed", allowed,
				"traceId", r.Context().Value(middlewares.ContextKey("traceId")))

			w.WriteHeader(http.StatusForbidden)
			w.Header().Set("Content-Type", "application/json")
			result, _ := json.Marshal(&models.ErrorResult{Errors: []string{"Forbidden: authentication or authorization failed"}})
			w.Write(result)
			returnResult = "forbidden"
			return
		}

		// Extract user information from OPA result for downstream handlers
		// Try to get the payload from the expressions (since we query for both allow and payload)
		if len(res) > 0 && len(res[0].Expressions) > 1 {
			// Second expression should be the payload
			if payloadMap, ok := res[0].Expressions[1].Value.(map[string]interface{}); ok {
				if verified, ok := payloadMap["verified"].(bool); ok && verified {
					user := &User{
						Email: getStringFromMap(payloadMap, "email"),
						ID:    getStringFromMap(payloadMap, "sub"),
						Name:  getStringFromMap(payloadMap, "name"),
					}
					newReq := r.WithContext(context.WithValue(r.Context(), UserKey, user))
					next.ServeHTTP(w, newReq)
					return
				}
			}
		}

		// If we can't extract user info, still proceed (OPA allowed it)
		next.ServeHTTP(w, r)
	})
}

func getStringFromMap(m map[string]interface{}, key string) string {
	if val, ok := m[key]; ok {
		if str, ok := val.(string); ok {
			return str
		}
	}
	return ""
}

func loadOpaQuery() *rego.PreparedEvalQuery {
	// Use embedded policy instead of loading from file
	// Enable capabilities for HTTP sending (required for JWKS fetching)
	ctx := context.Background()
	query, err := rego.New(
		rego.Query("data.authz_adv.allow; data.authz_adv.payload; input.path"),
		rego.Module("authz_adv.rego", embeddedPolicy),
	).PrepareForEval(ctx)
	if err != nil {
		log.Fatalf("failed to create rego query. Error: %v", err)
	}

	return &query
}
