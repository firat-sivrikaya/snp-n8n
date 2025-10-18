#!/bin/bash

# Test script for Genotype of Interest Manager workflow
# This script sends test RSIDs to the n8n workflow and displays results

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
N8N_HOST="${N8N_HOST:-localhost}"
N8N_PORT="${N8N_PORT:-5678}"
N8N_PROTOCOL="${N8N_PROTOCOL:-http}"
WEBHOOK_PATH="genotype-manager"

# Full webhook URL
WEBHOOK_URL="${N8N_PROTOCOL}://${N8N_HOST}:${N8N_PORT}/webhook/${WEBHOOK_PATH}"

echo "======================================"
echo "Genotype Manager Workflow Test"
echo "======================================"
echo ""
echo "Webhook URL: ${WEBHOOK_URL}"
echo ""

# Function to test with RSIDs
test_rsids() {
  local test_name=$1
  local rsids=$2

  echo -e "${YELLOW}Test: ${test_name}${NC}"
  echo "RSIDs: ${rsids}"
  echo ""

  # Send request
  response=$(curl -s -X POST "${WEBHOOK_URL}" \
    -H "Content-Type: application/json" \
    -d "${rsids}" \
    -w "\nHTTP_CODE:%{http_code}")

  # Extract HTTP code
  http_code=$(echo "$response" | grep "HTTP_CODE" | cut -d':' -f2)
  response_body=$(echo "$response" | sed '/HTTP_CODE/d')

  # Check if successful
  if [ "$http_code" = "200" ]; then
    echo -e "${GREEN}✓ Success (HTTP $http_code)${NC}"
    echo "Response:"
    echo "$response_body" | jq '.' 2>/dev/null || echo "$response_body"
  else
    echo -e "${RED}✗ Failed (HTTP $http_code)${NC}"
    echo "Response:"
    echo "$response_body"
  fi

  echo ""
  echo "--------------------------------------"
  echo ""
}

# Test 1: Well-documented SNPs (APOE - Alzheimer's)
test_rsids "APOE SNPs (Alzheimer's risk)" '{
  "rsids": ["rs7412", "rs429358"]
}'

# Wait a bit between tests
sleep 2

# # Test 2: Athletic performance SNP
# test_rsids "ACTN3 SNP (Athletic performance)" '{
#   "rsids": ["rs1815739"]
# }'

# # Wait a bit between tests
# sleep 2

# # Test 3: Multiple diverse SNPs
# test_rsids "Multiple diverse SNPs" '{
#   "rsids": ["rs4420638", "rs6152", "rs1801133"]
# }'

# # Wait a bit between tests
# sleep 2

# # Test 4: Invalid RSID (should handle gracefully)
# test_rsids "Invalid RSID (error handling)" '{
#   "rsids": ["rs999999999999"]
# }'

# # Wait a bit between tests
# sleep 2

# # Test 5: Mix of valid and invalid
# test_rsids "Mix of valid and invalid RSIDs" '{
#   "rsids": ["rs7412", "invalid", "rs429358", "rs123"]
# }'

echo "======================================"
echo "All tests completed!"
echo "======================================"
echo ""
echo "To verify results in MongoDB:"
echo "docker exec -it snp-mongodb mongosh -u snp_admin -p Safe\\!23\\!a --authenticationDatabase admin"
echo ""
echo "Then run:"
echo "use snp_analysis"
echo "db.genotypes_of_interest.find().pretty()"
echo ""
echo "Or count results:"
echo "db.genotypes_of_interest.countDocuments()"
echo ""
