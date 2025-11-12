#!/bin/bash

# OPA Authorization Test Script
# This script tests the OPA authorization system

set -e

echo "=========================================="
echo "OPA Authorization Test Suite"
echo "=========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
KEYCLOAK_URL="http://localhost:8081"
API_URL="http://localhost:8001"
CLIENT_ID="goapitemplate-api"
USERNAME="testuser@gmail.com"
PASSWORD="password123"

# Get client secret from Keycloak
echo "Step 1: Retrieving client secret from Keycloak..."
ADMIN_TOKEN=$(curl -s -X POST ${KEYCLOAK_URL}/realms/master/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "client_id=admin-cli" \
  -d "username=admin" \
  -d "password=admin" \
  -d "grant_type=password" | jq -r '.access_token')

if [ "$ADMIN_TOKEN" == "null" ] || [ -z "$ADMIN_TOKEN" ]; then
  echo -e "${RED}✗ Failed to get admin token. Is Keycloak running?${NC}"
  exit 1
fi

CLIENT_SECRET=$(curl -s -X GET "${KEYCLOAK_URL}/admin/realms/goapitemplate/clients" \
  -H "Authorization: Bearer $ADMIN_TOKEN" | jq -r '.[] | select(.clientId=="goapitemplate-api") | .secret')

if [ "$CLIENT_SECRET" == "null" ] || [ -z "$CLIENT_SECRET" ]; then
  echo -e "${RED}✗ Failed to get client secret${NC}"
  exit 1
fi

echo -e "${GREEN}✓ Client secret retrieved${NC}"
echo ""

# Get access token
echo "Step 2: Getting access token for ${USERNAME}..."
TOKEN_RESPONSE=$(curl -s -X POST ${KEYCLOAK_URL}/realms/goapitemplate/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "client_id=${CLIENT_ID}" \
  -d "client_secret=${CLIENT_SECRET}" \
  -d "username=${USERNAME}" \
  -d "password=${PASSWORD}" \
  -d "grant_type=password")

TOKEN=$(echo $TOKEN_RESPONSE | jq -r '.access_token')

if [ "$TOKEN" == "null" ] || [ -z "$TOKEN" ]; then
  echo -e "${RED}✗ Failed to get access token${NC}"
  echo "Response: $TOKEN_RESPONSE"
  exit 1
fi

echo -e "${GREEN}✓ Access token obtained${NC}"
echo ""

# Display token claims
echo "Step 3: Verifying token claims..."
echo "$TOKEN" | cut -d. -f2 | base64 -d 2>/dev/null | jq '{aud, email, email_verified, scope, name}'
echo ""

# Test 1: Unauthenticated request (should fail)
echo "Test 1: Unauthenticated request to /person/1"
RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" ${API_URL}/person/1)
if [ "$RESPONSE" == "401" ]; then
  echo -e "${GREEN}✓ PASS: Got 401 Unauthorized (expected)${NC}"
else
  echo -e "${RED}✗ FAIL: Expected 401, got ${RESPONSE}${NC}"
fi
echo ""

# Test 2: Authenticated request (should succeed or 404)
echo "Test 2: Authenticated request to /person/1"
RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" -H "Authorization: Bearer $TOKEN" ${API_URL}/person/1)
if [ "$RESPONSE" == "200" ] || [ "$RESPONSE" == "404" ]; then
  echo -e "${GREEN}✓ PASS: Got ${RESPONSE} (authentication and authorization succeeded)${NC}"
else
  echo -e "${RED}✗ FAIL: Expected 200 or 404, got ${RESPONSE}${NC}"
fi
echo ""

# Test 3: Public endpoint (no auth required)
echo "Test 3: Public endpoint /health"
RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" ${API_URL}/health)
if [ "$RESPONSE" == "200" ]; then
  echo -e "${GREEN}✓ PASS: Got 200 OK${NC}"
else
  echo -e "${RED}✗ FAIL: Expected 200, got ${RESPONSE}${NC}"
fi
echo ""

# Test 4: Create a person
echo "Test 4: Create a person via POST /person"
CREATE_RESPONSE=$(curl -s -X POST ${API_URL}/person \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"name\": \"Test Person $(date +%s)\", \"email\": \"test$(date +%s)@example.com\"}")

PERSON_ID=$(echo $CREATE_RESPONSE | jq -r '.id')
if [ "$PERSON_ID" != "null" ] && [ -n "$PERSON_ID" ]; then
  echo -e "${GREEN}✓ PASS: Person created with ID: ${PERSON_ID}${NC}"

  # Test 5: Retrieve the person
  echo ""
  echo "Test 5: Retrieve person ${PERSON_ID}"
  GET_RESPONSE=$(curl -s -H "Authorization: Bearer $TOKEN" ${API_URL}/person/${PERSON_ID})
  RETRIEVED_NAME=$(echo $GET_RESPONSE | jq -r '.name')

  if [ "$RETRIEVED_NAME" != "null" ] && [ -n "$RETRIEVED_NAME" ]; then
    echo -e "${GREEN}✓ PASS: Person retrieved successfully${NC}"
    echo "Person details:"
    echo $GET_RESPONSE | jq '{id, name, email, update_user}'
  else
    echo -e "${RED}✗ FAIL: Could not retrieve person${NC}"
  fi
else
  echo -e "${RED}✗ FAIL: Could not create person${NC}"
  echo "Response: $CREATE_RESPONSE"
fi

echo ""
echo "=========================================="
echo "Test Suite Complete"
echo "=========================================="
echo ""
echo "OPA Policy (auth/authz.rego):"
echo "  - Email must end with @gmail.com"
echo "  - Email must be verified"
echo "  - Path must start with /person"
echo ""
echo "To modify the policy, edit: auth/authz.rego"
echo "Then rebuild: docker compose build app && docker compose up -d app"
