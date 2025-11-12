#!/bin/bash
set -e

echo "🚀 Setting up development environment..."

# Install Go dependencies
echo "📦 Installing Go dependencies..."
go mod download

# Install development tools
echo "🔧 Installing Go development tools..."
go install github.com/swaggo/swag/cmd/swag@latest
go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest
go install honnef.co/go/tools/cmd/staticcheck@latest
go install github.com/jstemmer/go-junit-report@latest

# Wait for PostgreSQL to be ready
echo "⏳ Waiting for PostgreSQL to be ready..."
until pg_isready -h localhost -p 5432 -U postgres; do
  echo "Waiting for postgres..."
  sleep 2
done

# Wait for Redis to be ready
echo "⏳ Waiting for Redis to be ready..."
until redis-cli -h localhost -p 6379 -a devpassword ping > /dev/null 2>&1; do
  echo "Waiting for redis..."
  sleep 2
done

# Run database migrations
echo "🗄️  Running database migrations..."
go run main.go &
PID=$!
sleep 5
kill $PID || true

# Setup Claude Code alias
echo "🤖 Setting up Claude Code alias..."
if ! grep -q "alias ccode=" ~/.bashrc; then
  echo 'alias ccode="npx -y @anthropic-ai/claude-code --dangerously-skip-permissions"' >> ~/.bashrc
  echo "Added 'ccode' alias to ~/.bashrc"
fi

echo "✅ Development environment setup complete!"
echo ""
echo "📝 Next steps:"
echo "  1. Update AUTH_CONFIG_URL and AUTH_AUDIENCE in .devcontainer/docker-compose.yml"
echo "  2. Or create a .env file with your configuration"
echo "  3. Run: go run main.go"
echo "  4. Access Swagger UI at: http://localhost:8000/swagger/index.html"
echo ""
echo "💡 You can use 'ccode' to run Claude Code CLI"
