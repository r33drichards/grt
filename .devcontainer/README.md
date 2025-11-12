# Development Container Configuration

This directory contains the configuration for GitHub Codespaces and VS Code Dev Containers.

## What's Included

- **Go 1.23**: Latest Go development environment
- **Node.js LTS**: For running npm/npx tools
- **PostgreSQL 15**: Database service (automatically started)
- **Redis 7**: Cache service (automatically started)
- **VS Code Extensions**: Go, Docker, Kubernetes, OPA, YAML support
- **Development Tools**: swag, sqlc, staticcheck, go-junit-report
- **Docker-in-Docker**: For building and running containers
- **kubectl**: For Kubernetes development
- **Claude Code CLI**: Accessible via `ccode` alias

## Quick Start

### GitHub Codespaces

1. Click "Code" → "Create codespace on main"
2. Wait for the environment to build (first time takes ~3-5 minutes)
3. Once ready, the database and Redis will be running automatically
4. Update `AUTH_CONFIG_URL` and `AUTH_AUDIENCE` in `.devcontainer/docker-compose.yml` or create a `.env` file
5. Run: `go run main.go`
6. Access the API at `http://localhost:8000/swagger/index.html`

### VS Code Dev Containers

1. Install the "Dev Containers" extension
2. Open the command palette (F1)
3. Select "Dev Containers: Reopen in Container"
4. Follow steps 4-6 from Codespaces instructions above

## Configuration

### Environment Variables

The devcontainer sets up default environment variables in `docker-compose.yml`. You can override them by:

1. Creating a `.env` file in the project root (recommended)
2. Editing `.devcontainer/docker-compose.yml` directly

**Important**: Update these placeholder values before running:
- `AUTH_CONFIG_URL`: Your OpenID configuration endpoint
- `AUTH_AUDIENCE`: Your API's expected JWT audience

### Database

- **Connection String**: `postgres://postgres:devpassword@localhost:5432/goapitemplate?sslmode=disable`
- **Host**: `localhost` (within the container)
- **Port**: `5432`
- **Username**: `postgres`
- **Password**: `devpassword`
- **Database**: `goapitemplate`

Migrations run automatically during the post-create setup.

### Redis

- **Connection String**: `redis://localhost:6379`
- **Host**: `localhost`
- **Port**: `6379`
- **Password**: `devpassword`

### Ports

The following ports are automatically forwarded:

- **8000**: API Server (HTTP)
- **5432**: PostgreSQL
- **6379**: Redis

## Post-Create Script

The `post-create.sh` script runs automatically after container creation and:

1. Downloads Go dependencies
2. Installs development tools (swag, sqlc, staticcheck)
3. Waits for PostgreSQL and Redis to be ready
4. Runs database migrations

## Customization

### Adding VS Code Extensions

Edit `devcontainer.json` and add extension IDs to the `extensions` array:

```json
"extensions": [
  "golang.go",
  "your-extension-id-here"
]
```

### Adding System Packages

Modify the `app` service in `docker-compose.yml` or add commands to `post-create.sh`.

### Changing Go Version

Update the image tag in `docker-compose.yml`:

```yaml
image: mcr.microsoft.com/devcontainers/go:1-1.24-bookworm
```

## Troubleshooting

### PostgreSQL not ready

If migrations fail, wait a few more seconds and manually run:
```bash
go run main.go
```

### Auth errors

Update `AUTH_CONFIG_URL` and `AUTH_AUDIENCE` to valid values from your OAuth2/OpenID provider.

### Redis connection errors

Ensure Redis is running:
```bash
redis-cli -h localhost -p 6379 -a devpassword ping
```

## Learn More

- [GitHub Codespaces Documentation](https://docs.github.com/en/codespaces)
- [VS Code Dev Containers](https://code.visualstudio.com/docs/devcontainers/containers)
