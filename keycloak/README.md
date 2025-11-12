# Keycloak Configuration

This directory contains the Keycloak realm configuration for local OAuth2/OIDC authentication.

## Overview

Keycloak is an open-source Identity and Access Management solution that provides OAuth2/OIDC authentication for the Go API Template.

## Configuration

The `realm.json` file defines:

- **Realm Name**: `goapitemplate`
- **Client ID**: `goapitemplate-api`
- **Access Token Lifespan**: 5 minutes (300 seconds)
- **Redirect URIs**: Configured for localhost:8000 and localhost:3000

## Default Users

Two test users are pre-configured:

### Test User
- **Email**: `testuser@gmail.com`
- **Password**: `password123`
- **Roles**: `user`
- **Claims**: `given_name=Test`, `family_name=User`

### Admin User
- **Email**: `admin@gmail.com`
- **Password**: `admin123`
- **Roles**: `admin`, `user`
- **Claims**: `given_name=Admin`, `family_name=User`

## Accessing Keycloak

Once running via `docker compose up`:

- **Keycloak Admin Console**: http://localhost:8080
- **Admin Username**: `admin`
- **Admin Password**: Value of `KEYCLOAK_ADMIN_PASSWORD` (default: `admin`)

## OpenID Configuration

The application automatically reads the OpenID configuration from:
```
http://keycloak:8080/realms/goapitemplate/.well-known/openid-configuration
```

For external access (e.g., from your local machine or Postman), use:
```
http://localhost:8080/realms/goapitemplate/.well-known/openid-configuration
```

## Getting an Access Token

### Using Password Grant (for testing)

```bash
curl -X POST "http://localhost:8080/realms/goapitemplate/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "client_id=goapitemplate-api" \
  -d "grant_type=password" \
  -d "username=testuser@gmail.com" \
  -d "password=password123" \
  -d "scope=openid profile email"
```

The response will include an `access_token` that you can use to authenticate API requests.

### Using the Token

Add the access token to your API requests:

```bash
curl -H "Authorization: Bearer YOUR_ACCESS_TOKEN" \
  http://localhost:8000/person/1
```

## Customizing the Realm

To modify the realm configuration:

1. Edit `realm.json` directly, or
2. Make changes in the Keycloak Admin Console and export the realm:
   - Go to Realm Settings → Partial Export
   - Select what to export
   - Download and replace `realm.json`

## Database

Keycloak uses the same PostgreSQL database as the application, but in a separate database schema named `keycloak`. This is automatically created by Keycloak on first startup.

## Security Notes

**Important**: The default passwords and configuration are for development only. For production:

- Change all default passwords
- Enable HTTPS (`KC_HOSTNAME_STRICT_HTTPS=true`)
- Use proper hostname configuration
- Enable client secrets for the OAuth client
- Configure proper redirect URIs
- Review and adjust token lifespans
- Enable brute force protection settings

## Troubleshooting

### Keycloak fails to start

- Ensure PostgreSQL is running and accessible
- Check that the `POSTGRES_PASSWORD` environment variable is set
- Check Keycloak logs: `docker compose logs keycloak`

### Realm not imported

- Verify the `realm.json` file is properly mounted
- Check for JSON syntax errors in `realm.json`
- Ensure the `--import-realm` flag is in the Keycloak command

### Token validation fails

- Ensure `AUTH_CONFIG_URL` points to the correct OpenID configuration endpoint
- Verify `AUTH_AUDIENCE` matches the client ID (`goapitemplate-api`)
- Check that the token hasn't expired (default: 5 minutes)
