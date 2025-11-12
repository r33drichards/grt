# Devcontainer Configuration Update

## What Changed

The devcontainer configuration has been updated to remove the conflicting docker-compose services. Previously, the devcontainer ran its own PostgreSQL and Redis instances which conflicted with the main `docker-compose.yml` stack.

### Before
- Devcontainer used `.devcontainer/docker-compose.yml` with PostgreSQL (port 5432) and Redis (port 6379)
- Main `docker-compose.yml` couldn't run due to port conflicts

### After
- Devcontainer only provides Go development environment
- All services (PostgreSQL, Redis, Keycloak, app) run via main `docker-compose.yml`
- No port conflicts

## Required Action: Rebuild Devcontainer

**IMPORTANT**: Since you're currently running in the old devcontainer with PostgreSQL/Redis still active, you need to rebuild the devcontainer for the changes to take effect.

### Steps to Apply Changes:

1. **Save your work and commit any changes**

2. **Rebuild the devcontainer**:
   - VS Code: Press `F1` → "Dev Containers: Rebuild Container"
   - GitHub Codespaces: Click the green button in bottom-left → "Codespaces: Rebuild Container"

3. **After rebuild, start docker compose**:
   ```bash
   cp .env.example .env
   # Edit .env and set passwords
   docker compose up -d
   ```

## Why Rebuild is Needed

The current devcontainer is still running with the old configuration that includes PostgreSQL and Redis services. These are occupying ports 5432 and 6379, preventing the main docker-compose stack from starting.

Rebuilding the devcontainer will:
- Remove the old PostgreSQL and Redis containers
- Start fresh with the new simplified devcontainer config
- Free up ports for docker-compose to use

## Verification

After rebuilding, verify no services are using the ports:
```bash
ss -tulpn | grep -E ':(5432|6379|8080|8000)'
```

This should return no results. Then you can successfully run:
```bash
docker compose up
```
