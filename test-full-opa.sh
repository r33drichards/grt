#!/bin/bash
set -e

echo "=========================================="
echo "Full OPA OAuth/OIDC Test"
echo "=========================================="

# Get admin token
echo "Getting admin token..."
ADMIN_TOKEN=$(curl -s -X POST http://localhost:8080/realms/master/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "client_id=admin-cli" \
  -d "username=admin" \
  -d "password=admin" \
  -d "grant_type=password" | jq -r '.access_token')

# Get client secret
echo "Getting client secret..."
CLIENT_SECRET=$(curl -s -X GET "http://localhost:8080/admin/realms/goapitemplate/clients" \
  -H "Authorization: Bearer $ADMIN_TOKEN" | jq -r '.[] | select(.clientId=="goapitemplate-api") | .secret')

echo "Client secret: $CLIENT_SECRET"

# Get user token
echo "Getting user token..."
curl -s -X POST http://localhost:8080/realms/goapitemplate/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "client_id=goapitemplate-api" \
  -d "client_secret=$CLIENT_SECRET" \
  -d "username=testuser@gmail.com" \
  -d "password=password123" \
  -d "grant_type=password" > /tmp/token_full.json

TOKEN=$(cat /tmp/token_full.json | jq -r '.access_token')

echo "Token obtained"
echo ""
echo "Token claims:"
echo "$TOKEN" | cut -d. -f2 | base64 -d 2>/dev/null | jq .

echo ""
echo "Testing API..."
curl -H @- http://localhost:8000/person/1 <<EOF
Authorization: Bearer $TOKEN
EOF

echo ""
