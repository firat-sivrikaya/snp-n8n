# Quick Deployment Guide - Genotype Manager Workflow

## ✅ Status
- **n8n**: Running at `http://localhost:5678`
- **Workflow File**: `workflows/genotype-manager.json` (ready to import)
- **MongoDB**: Configured in `docker/docker-compose.yml`

## 📋 Step-by-Step Deployment

### Step 1: Start MongoDB (if not already running)

```bash
cd docker
docker-compose up -d
```

Verify MongoDB is running:
```bash
docker ps | grep snp-mongodb
```

### Step 2: Open n8n in Browser

Open your browser and navigate to:
```
http://localhost:5678
```

**First Time Setup:**
- If this is your first time, n8n will ask you to create an account
- Fill in your details (this is local, no data is sent anywhere)
- Click "Get Started"

### Step 3: Import the Workflow

1. **Click on "Workflows" in the left sidebar**

2. **Click the "+" button or "Add Workflow" → "Import from File"**

3. **Select the workflow file:**
   - Navigate to: `/Users/firatsivrikaya/Repos/snp-n8n/workflows/genotype-manager.json`
   - Or drag and drop the file

4. **The workflow should now load** with all 15 nodes visible

### Step 4: Configure MongoDB Credentials

1. **Click on the "MongoDB Upsert" node** (it will have a warning icon)

2. **Click on "Create New Credentials"** in the credentials dropdown

3. **Fill in the MongoDB credentials:**
   - **Name**: `SNP Analysis MongoDB`
   - **Connection Type**: Choose "MongoDB Connection String"
   - **Connection String**:
     ```
     mongodb://snp_admin:SnpAnalysis2025@localhost:27017/snp_analysis?authSource=admin
     ```

4. **Click "Save"**

5. **Test the connection** by clicking "Test connection" (should show success)

### Step 5: Save the Workflow

1. **Click the "Save" button** in the top-right corner

2. **The workflow is now saved** and ready to activate

### Step 6: Activate the Workflow

1. **Toggle the "Inactive" switch** in the top-right corner to "Active"

2. **The webhook will now be live** and listening for requests

### Step 7: Get Your Webhook URL

After activation, the Webhook node will show the URL:

**Production Webhook URL:**
```
http://localhost:5678/webhook/genotype-manager
```

**Test Webhook URL (for development):**
```
http://localhost:5678/webhook-test/genotype-manager
```

## 🧪 Test the Workflow

### Option 1: Use the Test Script

```bash
cd /Users/firatsivrikaya/Repos/snp-n8n
./scripts/test-genotype-manager.sh
```

### Option 2: Manual cURL Test

```bash
curl -X POST http://localhost:5678/webhook/genotype-manager \
  -H "Content-Type: application/json" \
  -d '{
    "rsids": ["rs7412", "rs429358"]
  }'
```

### Expected Response

```json
{
  "success": true,
  "total_processed": 2,
  "complete": 2,
  "incomplete": 0,
  "rsids_processed": ["rs7412", "rs429358"],
  "timestamp": "2025-10-18T19:30:00.000Z"
}
```

## 📊 View Results in MongoDB

```bash
# Connect to MongoDB
docker exec -it snp-mongodb mongosh -u snp_admin -p SnpAnalysis2025 --authenticationDatabase admin

# Switch to database
use snp_analysis

# View all genotypes
db.genotypes_of_interest.find().pretty()

# Count documents
db.genotypes_of_interest.countDocuments()

# View specific RSID
db.genotypes_of_interest.find({ rsid: "rs7412" }).pretty()
```

## 🔍 Monitoring Executions

1. **In n8n UI**, click on "Executions" in the left sidebar

2. **View execution history:**
   - Success/failure status
   - Execution time
   - Input/output data

3. **Click on any execution** to see:
   - Node-by-node data flow
   - HTTP requests/responses
   - Errors (if any)

## 🐛 Troubleshooting

### Workflow Won't Activate

**Problem**: Error when toggling to Active
**Solution**: Check that all nodes are properly configured, especially MongoDB credentials

### MongoDB Connection Failed

**Problem**: "Connection refused" or "Authentication failed"
**Solution**:
1. Check MongoDB is running: `docker ps | grep snp-mongodb`
2. Verify credentials in `.env.example` match docker-compose.yml
3. Test connection: `mongosh -u snp_admin -p SnpAnalysis2025 --host localhost`

### Webhook Returns 404

**Problem**: POST to webhook returns 404
**Solution**:
1. Ensure workflow is **Active** (not just saved)
2. Use the correct URL (copy from Webhook node after activation)
3. Check n8n logs for errors

### No Data in MongoDB

**Problem**: Request succeeds but no data in database
**Solution**:
1. Check execution in n8n UI for errors
2. Verify MongoDB Upsert node executed successfully
3. Check MongoDB connection string is correct

## 🔧 Advanced: Configure n8n API (Optional)

For programmatic workflow management (n8n-mcp), configure API access:

1. **In n8n UI**, go to **Settings** → **API**

2. **Create an API Key:**
   - Click "Create API Key"
   - Give it a name: "MCP Access"
   - Copy the generated key

3. **Update n8n-mcp configuration:**
   ```bash
   # In your shell config or .env
   export N8N_API_URL="http://localhost:5678"
   export N8N_API_KEY="your-generated-api-key"
   ```

4. **Restart n8n-mcp** or Claude Desktop to pick up new credentials

## ✅ Verification Checklist

- [ ] n8n is running at http://localhost:5678
- [ ] MongoDB is running in Docker
- [ ] Workflow is imported
- [ ] MongoDB credentials are configured
- [ ] Workflow is activated
- [ ] Test request succeeds
- [ ] Data appears in MongoDB

## 📚 Next Steps

1. **Test with more RSIDs** - Use the test script with various SNPs
2. **Verify data quality** - Check SNPedia data extraction in MongoDB
3. **Start MongoDB** - Ensure MongoDB is always running when testing
4. **Implement Workflow 2** - SNP Analyzer workflow for user analysis

## 🆘 Getting Help

- **Workflow Documentation**: See `docs/workflow1-usage.md`
- **SNPedia Integration**: See `docs/snpedia-integration.md`
- **Architecture**: See `CLAUDE.md`
- **n8n Docs**: https://docs.n8n.io
