#!/bin/bash

echo "🚀 Starting vkanban and Claude Code..."

# Run vkanban in background
npx -y vkanban@0.0.121 &

# Run Claude Code in background
npx -y @anthropic-ai/claude-code --dangerously-skip-permissions &

echo "✅ Started vkanban and Claude Code in background terminals"
