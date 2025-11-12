package authz_adv

import future.keywords.if

default allow = false

# Main authorization rule - only allow if token is verified and passes our checks
allow if {
	payload.verified
	endswith(payload.email, "@gmail.com")
	startswith(input.path, "/person")
}

# JWT verification and payload extraction
# This follows the OPA OAuth/OIDC pattern from https://www.openpolicyagent.org/docs/latest/oauth-oidc/
payload := {"verified": true, "email": claims.email, "sub": claims.sub, "name": claims.name} if {
	[headers, claims, _] := io.jwt.decode(input.token)

	# Get OIDC discovery metadata (cached for 24 hours)
	metadata := metadata_discovery(claims.iss)

	# Get JWKS from the discovered endpoint (cached for 1 hour)
	jwks := jwks_request(metadata.jwks_uri).raw_body

	# Verify the token signature using RS256 and JWKS
	io.jwt.verify_rs256(input.token, jwks)
}

# Default payload for invalid/unverified tokens
default payload := {"verified": false, "email": "", "sub": "", "name": ""}

# Cache OIDC discovery metadata for 24 hours
metadata_discovery(issuer) := http.send({
	"url": concat("", [issuer, "/.well-known/openid-configuration"]),
	"method": "GET",
	"force_cache": true,
	"force_cache_duration_seconds": 86400,
}).body

# Cache JWKS response for 1 hour to handle key rotation
jwks_request(url) := http.send({
	"url": url,
	"method": "GET",
	"force_cache": true,
	"force_cache_duration_seconds": 3600,
})
