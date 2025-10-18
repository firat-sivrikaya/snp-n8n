# Workflow 1: Genotype of Interest Manager - Usage Guide

## Quick Start

### Prerequisites
1. MongoDB running (via Docker): `cd docker && docker-compose up -d`
2. n8n running locally: `npx n8n` or `n8n` (if installed globally)
3. Workflow imported in n8n

### Import Workflow

1. Open n8n: `http://localhost:5678`
2. Click **Workflows** → **Import from File**
3. Select `workflows/genotype-manager.json`
4. Click **Import**

### Configure MongoDB Credentials

1. Open the imported workflow
2. Click on the **MongoDB Upsert** node
3. Click **Create New Credentials** if not already configured
4. Enter connection details:
   - **Connection Type**: MongoDB Connection String
   - **Connection String**: `mongodb://snp_admin:SnpAnalysis2025@localhost:27017/snp_analysis?authSource=admin`
5. Click **Save**

### Activate Workflow

1. Click the **Active** toggle in the top-right corner
2. The workflow is now listening for webhook requests

## Usage

### Get Webhook URL

After activating, the Webhook node will display the URL:
```
http://localhost:5678/webhook/genotype-manager
```

### Send Request

#### Using cURL

```bash
curl -X POST http://localhost:5678/webhook/genotype-manager \
  -H "Content-Type: application/json" \
  -d '{
    "rsids": ["rs7412", "rs429358", "rs1815739"]
  }'
```

#### Using the Test Script

```bash
./scripts/test-genotype-manager.sh
```

This will run multiple test cases with different RSIDs.

#### Using Postman/Insomnia

- **Method**: POST
- **URL**: `http://localhost:5678/webhook/genotype-manager`
- **Headers**: `Content-Type: application/json`
- **Body** (JSON):
  ```json
  {
    "rsids": ["rs7412", "rs429358"]
  }
  ```

### Response Format

**Success Response:**
```json
{
  "success": true,
  "total_processed": 3,
  "complete": 3,
  "incomplete": 0,
  "rsids_processed": ["rs7412", "rs429358", "rs1815739"],
  "timestamp": "2025-10-18T10:30:00.000Z"
}
```

**Fields:**
- `success`: Always true if request processed
- `total_processed`: Number of RSIDs processed
- `complete`: RSIDs with complete data
- `incomplete`: RSIDs with missing/incomplete data
- `rsids_processed`: List of processed RSIDs
- `timestamp`: Processing timestamp

## Viewing Results in MongoDB

### Using MongoDB Shell

```bash
# Connect to MongoDB
docker exec -it snp-mongodb mongosh -u snp_admin -p SnpAnalysis2025 --authenticationDatabase admin

# Switch to database
use snp_analysis

# View all genotypes
db.genotypes_of_interest.find().pretty()

# View specific RSID
db.genotypes_of_interest.find({ rsid: "rs7412" }).pretty()

# Count total genotypes
db.genotypes_of_interest.countDocuments()

# Find incomplete data
db.genotypes_of_interest.find({ "sources.snpedia.data_complete": false }).pretty()
```

### Example Document

```javascript
{
  _id: ObjectId("..."),
  rsid: "rs7412",
  chromosome: "19",
  position: 45412079,
  gene: "APOE",
  sources: {
    snpedia: {
      version: 1,
      last_updated: ISODate("2025-10-18T10:30:00Z"),
      data_complete: true,
      url: "https://www.snpedia.com/index.php/rs7412",
      genotypes: [
        {
          genotype: "CC",
          magnitude: 2,
          repute: "good",
          summary: "Normal Alzheimer's risk...",
          page_url: "https://www.snpedia.com/index.php/rs7412(C;C)"
        },
        {
          genotype: "CT",
          magnitude: 0,
          repute: "not set",
          summary: "Typical risk",
          page_url: "https://www.snpedia.com/index.php/rs7412(C;T)"
        },
        {
          genotype: "TT",
          magnitude: 3,
          repute: "bad",
          summary: "Increased Alzheimer's risk...",
          page_url: "https://www.snpedia.com/index.php/rs7412(T;T)"
        }
      ],
      summary_text: "rs7412 is one of two SNPs in the APOE gene...",
      references: []
    }
  },
  created_at: ISODate("2025-10-18T10:30:00Z"),
  updated_at: ISODate("2025-10-18T10:30:00Z")
}
```

## Test RSIDs

Well-documented SNPs for testing:

| RSID | Gene | Description | Expected Genotypes |
|------|------|-------------|-------------------|
| rs7412 | APOE | Alzheimer's disease risk | CC, CT, TT |
| rs429358 | APOE | Alzheimer's disease risk | CC, CT, TT |
| rs1815739 | ACTN3 | Athletic performance | CC, CT, TT |
| rs4420638 | APOC1 | Alzheimer's disease | AA, AG, GG |
| rs6152 | Androgen Receptor | Hair loss | -- |
| rs1801133 | MTHFR | Folate metabolism | AA, AG, GG |

## Version Tracking

### Re-fetching Existing RSIDs

When you re-fetch an RSID that already exists:

```bash
# First fetch
curl -X POST http://localhost:5678/webhook/genotype-manager \
  -H "Content-Type: application/json" \
  -d '{"rsids": ["rs7412"]}'

# Check version in MongoDB
db.genotypes_of_interest.find({ rsid: "rs7412" }, { "sources.snpedia.version": 1 })
# Result: { version: 1 }

# Second fetch (re-fetch)
curl -X POST http://localhost:5678/webhook/genotype-manager \
  -H "Content-Type: application/json" \
  -d '{"rsids": ["rs7412"]}'

# Check version again
db.genotypes_of_interest.find({ rsid: "rs7412" }, { "sources.snpedia.version": 1 })
# Result: { version: 2 }
```

### Querying by Version

```javascript
// Find RSIDs updated today
db.genotypes_of_interest.find({
  "sources.snpedia.last_updated": {
    $gte: ISODate("2025-10-18T00:00:00Z")
  }
})

// Find RSIDs on version 1 (never updated)
db.genotypes_of_interest.find({
  "sources.snpedia.version": 1
})

// Find stale data (not updated in 30 days)
db.genotypes_of_interest.find({
  "sources.snpedia.last_updated": {
    $lt: new Date(Date.now() - 30*24*60*60*1000)
  }
})
```

## Error Handling

### Invalid RSID Format

```bash
curl -X POST http://localhost:5678/webhook/genotype-manager \
  -H "Content-Type: application/json" \
  -d '{"rsids": ["invalid", "rs123", "not-an-rsid"]}'
```

**Response:**
```json
{
  "success": true,
  "total_processed": 1,
  "complete": 0,
  "incomplete": 1,
  "rsids_processed": ["rs123"],
  "timestamp": "..."
}
```

Only valid RSIDs (matching `rs\d+`) are processed.

### SNP Not in SNPedia

```bash
curl -X POST http://localhost:5678/webhook/genotype-manager \
  -H "Content-Type: application/json" \
  -d '{"rsids": ["rs999999999999"]}'
```

**Response:**
```json
{
  "success": true,
  "total_processed": 1,
  "complete": 0,
  "incomplete": 1,
  "rsids_processed": ["rs999999999999"],
  "timestamp": "..."
}
```

**MongoDB Document:**
```javascript
{
  rsid: "rs999999999999",
  chromosome: null,
  position: null,
  gene: null,
  sources: {
    snpedia: {
      version: 1,
      last_updated: ISODate("..."),
      data_complete: false,  // <-- Marked as incomplete
      genotypes: [],
      summary_text: null
    }
  }
}
```

## Monitoring Workflow Execution

### In n8n UI

1. Open workflow in n8n
2. Click **Executions** tab at bottom
3. View execution history with timestamps
4. Click on execution to see:
   - Node-by-node data flow
   - HTTP requests/responses
   - MongoDB operations
   - Any errors

### Execution Logs

n8n logs will show:
```
Workflow "Genotype of Interest Manager" got started
Node "Webhook" got executed successfully
Node "Validate Input" got executed successfully
...
Workflow "Genotype of Interest Manager" finished successfully
```

## Performance Considerations

### Batch Size

Current: 5 concurrent requests

To adjust, edit the **Split in Batches** node:
- Smaller batch size (2-3): Slower but safer for rate limiting
- Larger batch size (10+): Faster but might trigger rate limits

### Timeout

Current: 30 seconds per HTTP request

To adjust, edit **HTTP Request** nodes → **Options** → **Timeout**

### Typical Processing Times

| RSIDs | Genotypes | Time |
|-------|-----------|------|
| 1 | 3 | ~2-3 seconds |
| 5 | 15 | ~5-8 seconds |
| 10 | 30 | ~10-15 seconds |
| 50 | 150 | ~60-90 seconds |

## Troubleshooting

### Workflow Not Responding

1. Check n8n is running: `http://localhost:5678`
2. Check workflow is **Active** (toggle in top-right)
3. Check webhook URL in Webhook node

### MongoDB Connection Error

1. Check MongoDB is running: `docker ps | grep snp-mongodb`
2. Check credentials in MongoDB node
3. Test connection: `mongosh -u snp_admin -p SnpAnalysis2025 --host localhost`

### Partial Data / Incomplete Results

This is normal for:
- New/rare SNPs not well-documented in SNPedia
- SNPs with only partial genotype data
- Private/proprietary SNP data

Check MongoDB for `data_complete: false` flag.

### HTTP Timeout Errors

- SNPedia might be slow
- Increase timeout in HTTP Request nodes
- Check network connectivity

## Next Steps

After populating the genotype database:
1. Use **Workflow 2: SNP Analyzer** to analyze user SNP dumps
2. Query MongoDB directly for custom analyses
3. Export data for visualization/reporting
4. Add more RSIDs over time to expand database

## Support

- **SNPedia Documentation**: See `docs/snpedia-integration.md`
- **MongoDB Schema**: See `CLAUDE.md` → Data Models
- **Test Script**: `./scripts/test-genotype-manager.sh`
