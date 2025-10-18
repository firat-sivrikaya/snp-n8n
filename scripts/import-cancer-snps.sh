#!/bin/bash

# Import Cancer-Related SNPs to Genotype of Interest Manager
# Source: https://www.eupedia.com/genetics/cancer_related_snp.shtml
# This script imports 152 cancer-related SNPs from Eupedia into the database

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
N8N_HOST="${N8N_HOST:-localhost}"
N8N_PORT="${N8N_PORT:-5678}"
N8N_PROTOCOL="${N8N_PROTOCOL:-http}"
WEBHOOK_PATH="genotype-manager"
BATCH_SIZE=10
DELAY_BETWEEN_BATCHES=3

# Full webhook URL
WEBHOOK_URL="${N8N_PROTOCOL}://${N8N_HOST}:${N8N_PORT}/webhook/${WEBHOOK_PATH}"

# All cancer-related RSIDs from Eupedia
ALL_RSIDS=(
  "rs1015362" "rs10380" "rs1042522" "rs1042638" "rs1042838"
  "rs1045485" "rs1047972" "rs10486567" "rs1049174" "rs10492519"
  "rs10505477" "rs10505483" "rs1051730" "rs1052133" "rs10795668"
  "rs10896449" "rs10993994" "rs11083846" "rs11571746" "rs11571747"
  "rs11571833" "rs1219648" "rs12255372" "rs1229984" "rs12953717"
  "rs13149290" "rs13281615" "rs13387042" "rs13397985" "rs1408799"
  "rs1447295" "rs144848" "rs1545985" "rs1571801" "rs1573496"
  "rs162049" "rs16260" "rs16892766" "rs16901979" "rs16942"
  "rs17468277" "rs17483466" "rs17879961" "rs1799944" "rs1799950"
  "rs1799954" "rs1799966" "rs1800056" "rs1800057" "rs1800058"
  "rs1800562" "rs1800629" "rs1801131" "rs1801133" "rs1801270"
  "rs1801426" "rs1801516" "rs1801673" "rs1805007" "rs1805008"
  "rs1805009" "rs1859962" "rs1864010" "rs2056116" "rs2072797"
  "rs2074522" "rs2107301" "rs212090" "rs2167270" "rs2227311"
  "rs2227928" "rs2227945" "rs2238135" "rs2273535" "rs2279744"
  "rs2294008" "rs2306536" "rs2333227" "rs2420946" "rs251177"
  "rs2710646" "rs2736098" "rs2854344" "rs2981582" "rs2987983"
  "rs3092856" "rs3132453" "rs3176336" "rs3218005" "rs3218536"
  "rs3218695" "rs3218707" "rs34330" "rs351855" "rs361525"
  "rs36686" "rs3731239" "rs3802842" "rs3803662" "rs3817198"
  "rs3842" "rs401681" "rs4151620" "rs4415084" "rs4430796"
  "rs4444903" "rs4464148" "rs4624820" "rs4633" "rs4680"
  "rs4700485" "rs4712653" "rs4779584" "rs4845618" "rs4845622"
  "rs4911414" "rs4939827" "rs4986761" "rs4986850" "rs4987047"
  "rs4987117" "rs4987945" "rs521102" "rs523349" "rs5275"
  "rs5743815" "rs5945572" "rs608995" "rs629242" "rs664143"
  "rs6684439" "rs672888" "rs6939340" "rs6983267" "rs710521"
  "rs7176508" "rs719725" "rs7300972" "rs735665" "rs750749"
  "rs7538876" "rs760805" "rs7652331" "rs766173" "rs7797466"
  "rs7903146" "rs801114" "rs8034191" "rs8192284" "rs853360"
  "rs872071" "rs889312" "rs9230" "rs9295536" "rs9296925"
  "rs9370729" "rs944289" "rs9642880" "rs965513" "rs995030"
  "rs997669"
)

TOTAL_RSIDS=${#ALL_RSIDS[@]}

echo "======================================"
echo "Cancer-Related SNPs Import"
echo "======================================"
echo ""
echo -e "${BLUE}Source: Eupedia Cancer-Related SNPs${NC}"
echo -e "${BLUE}URL: https://www.eupedia.com/genetics/cancer_related_snp.shtml${NC}"
echo ""
echo "Webhook URL: ${WEBHOOK_URL}"
echo "Total RSIDs to import: ${TOTAL_RSIDS}"
echo "Batch size: ${BATCH_SIZE}"
echo "Delay between batches: ${DELAY_BETWEEN_BATCHES}s"
echo ""
echo "======================================"
echo ""

# Function to send batch of RSIDs
import_batch() {
  local batch_num=$1
  local rsids_json=$2

  echo -e "${YELLOW}Batch ${batch_num}: Importing...${NC}"

  # Send request
  response=$(curl -s -X POST "${WEBHOOK_URL}" \
    -H "Content-Type: application/json" \
    -d "${rsids_json}" \
    -w "\nHTTP_CODE:%{http_code}")

  # Extract HTTP code
  http_code=$(echo "$response" | grep "HTTP_CODE" | cut -d':' -f2)
  response_body=$(echo "$response" | sed '/HTTP_CODE/d')

  # Check if successful
  if [ "$http_code" = "200" ]; then
    echo -e "${GREEN}✓ Success (HTTP $http_code)${NC}"

    # Parse and display summary
    total=$(echo "$response_body" | jq -r '.total_processed' 2>/dev/null || echo "N/A")
    complete=$(echo "$response_body" | jq -r '.complete' 2>/dev/null || echo "N/A")
    incomplete=$(echo "$response_body" | jq -r '.incomplete' 2>/dev/null || echo "N/A")

    echo "  Processed: ${total} | Complete: ${complete} | Incomplete: ${incomplete}"
  else
    echo -e "${RED}✗ Failed (HTTP $http_code)${NC}"
    echo "Response: $response_body"
  fi

  echo ""
}

# Process RSIDs in batches
batch_num=1
rsids_batch=()
current_index=0

for rsid in "${ALL_RSIDS[@]}"; do
  rsids_batch+=("\"$rsid\"")
  current_index=$((current_index + 1))

  # When batch is full or we've reached the end
  if [ ${#rsids_batch[@]} -eq $BATCH_SIZE ] || [ $current_index -eq $TOTAL_RSIDS ]; then
    # Create JSON array
    rsids_json=$(printf '%s,' "${rsids_batch[@]}")
    rsids_json="{\"rsids\":[${rsids_json%,}]}"

    # Import batch
    import_batch "$batch_num" "$rsids_json"

    # Reset batch array
    rsids_batch=()
    batch_num=$((batch_num + 1))

    # Wait between batches (except for last one)
    if [ $current_index -lt $TOTAL_RSIDS ]; then
      echo "Waiting ${DELAY_BETWEEN_BATCHES}s before next batch..."
      echo ""
      sleep $DELAY_BETWEEN_BATCHES
    fi
  fi
done

echo "======================================"
echo -e "${GREEN}Import completed!${NC}"
echo "======================================"
echo ""
echo "Total RSIDs imported: ${TOTAL_RSIDS}"
echo ""
echo "To verify results in MongoDB:"
echo "docker exec -it snp-mongodb mongosh -u snp_admin -p Safe\\!23\\!a --authenticationDatabase admin"
echo ""
echo "Then run:"
echo "use snp_analysis"
echo "db.genotypes_of_interest.countDocuments()"
echo "db.genotypes_of_interest.find({\"sources.snpedia.data_complete\": true}).count()"
echo "db.genotypes_of_interest.find({\"sources.snpedia.data_complete\": false}).count()"
echo ""
