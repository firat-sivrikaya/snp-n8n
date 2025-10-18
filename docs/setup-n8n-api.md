# Setting Up n8n API Access

To use n8n-mcp for programmatic workflow management, you need to configure API access in n8n.

## Steps to Enable API Access

### 1. Open n8n Settings

1. Open n8n at `http://localhost:5678`
2. Click on your **profile icon** (bottom-left corner)
3. Click **Settings**

### 2. Navigate to API Settings

1. In the Settings sidebar, click on **API**
2. You'll see the "Personal API Keys" section

### 3. Create an API Key

1. Click **"Create API Key"** button
2. Give it a name: `MCP Access` or `Local Development`
3. Click **"Create"**
4. **Copy the generated API key** immediately (you won't be able to see it again)

Example API key format: `n8n_api_1234567890abcdef1234567890abcdef`

### 4. Configure n8n-mcp

Set the environment variables for n8n-mcp:

**Option A: Set in your shell profile** (Permanent)

Add to `~/.zshrc` or `~/.bashrc`:
```bash
export N8N_API_URL="http://localhost:5678"
export N8N_API_KEY="your_api_key_here"
```

Then reload:
```bash
source ~/.zshrc  # or ~/.bashrc
```

**Option B: Set for current session** (Temporary)
```bash
export N8N_API_URL="http://localhost:5678"
export N8N_API_KEY="your_api_key_here"
```

**Option C: Create .env file in project**
```bash
# In /Users/firatsivrikaya/Repos/snp-n8n/.env
N8N_API_URL=http://localhost:5678
N8N_API_KEY=your_api_key_here
```

### 5. Test the Connection

After setting the environment variables, test the connection:

```bash
# This should now work
curl -X GET http://localhost:5678/api/v1/workflows \
  -H "X-N8N-API-KEY: your_api_key_here"
```

Or restart Claude Desktop to pick up the new environment variables and n8n-mcp should work.

## Using n8n-mcp After Setup

Once configured, you can use n8n-mcp tools:

```javascript
// List workflows
mcp__n8n-mcp__n8n_list_workflows()

// Get workflow details
mcp__n8n-mcp__n8n_get_workflow({ id: "workflow_id" })

// Update workflow (activate/deactivate)
mcp__n8n-mcp__n8n_update_partial_workflow({
  id: "workflow_id",
  operations: [{
    type: "updateSettings",
    settings: { active: true }
  }]
})
```

## Troubleshooting

### Authentication Error
- Verify API key is correct
- Check `N8N_API_URL` points to correct n8n instance
- Ensure n8n is running
- Restart Claude Desktop after setting environment variables

### API Not Available in Settings
- Some n8n versions require enabling API via environment variable
- Add to n8n startup: `N8N_API_BASIC_AUTH_ACTIVE=false`
- Restart n8n

## Security Note

⚠️ **Keep your API key secure!**
- Never commit API keys to git
- Don't share API keys publicly
- Use environment variables, not hardcoded values
- Rotate API keys periodically
