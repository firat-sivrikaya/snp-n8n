# SNP Genotype Analysis System

## Project Overview

This project implements an automated SNP (Single Nucleotide Polymorphism) genotype analysis system using n8n workflows and MongoDB. The system allows users to upload their genetic data (SNP dumps) and receive personalized analysis based on scientifically-relevant genotypes of interest.

**Session Started**: 2025-10-18
**Git Branch**: main
**Status**: Initial Development

---

## Business Context & Domain

### What are SNPs?
Single Nucleotide Polymorphisms (SNPs) are variations in a single nucleotide (DNA building block) that occur at specific positions in the genome. They are identified by unique RSID (Reference SNP cluster ID) identifiers (e.g., rs1234567).

### Genotype Notation
Each SNP position can have different genotypes represented by two alleles:
- Examples: `AA`, `GG`, `CC`, `TT`, `AG`, `CT`, `GC`, etc.
- Each combination has different biological meanings and implications

### Use Case
Users want to:
1. Upload their personal SNP dump (from services like 23andMe, AncestryDNA, etc.)
2. Compare their genotypes against scientifically-relevant SNPs
3. Receive explanations of what their specific genotypes mean
4. Export results in various formats (CSV initially, others in future)

---

## System Architecture

### High-Level Design

```
┌─────────────────────────────────────────────────────────┐
│                    n8n Workflows                         │
├─────────────────────────────────────────────────────────┤
│                                                           │
│  ┌─────────────────────────────────────────────────┐   │
│  │  Workflow 1: Genotype of Interest Manager       │   │
│  │  - Input: List of RSIDs                         │   │
│  │  - Fetch context & explanations                 │   │
│  │  - Parse genotype meanings (AA, GC, etc.)       │   │
│  │  - Store in MongoDB                             │   │
│  └─────────────────────────────────────────────────┘   │
│                         ↓                                │
│                   [MongoDB]                              │
│                         ↑                                │
│  ┌─────────────────────────────────────────────────┐   │
│  │  Workflow 2: SNP Analyzer                       │   │
│  │  - Input: User SNP dump file                    │   │
│  │  - Parse SNP data                               │   │
│  │  - Query genotype of interest DB                │   │
│  │  - Match user genotypes with database           │   │
│  │  - Generate personalized report                 │   │
│  │  - Output: CSV (+ future formats)               │   │
│  └─────────────────────────────────────────────────┘   │
│                                                           │
└─────────────────────────────────────────────────────────┘
```

### Component Breakdown

1. **Workflow 1: Genotype of Interest Manager**
   - **Purpose**: Curate and maintain the database of scientifically relevant SNPs
   - **Input**: List of RSIDs to research
   - **Processing**:
     - Search scientific databases/APIs for each RSID
     - Extract context, purpose, and associated traits
     - Identify all possible genotypes and their meanings
     - Structure and validate data
   - **Output**: Structured records in MongoDB

2. **Workflow 2: SNP Analyzer**
   - **Purpose**: Analyze user's genetic data against curated genotypes
   - **Input**: SNP dump file (various formats: TXT, CSV, etc.)
   - **Processing**:
     - Parse uploaded SNP file
     - Extract RSID and genotype pairs
     - Query MongoDB for matching RSIDs in genotype DB
     - Match user's genotype with stored meanings
     - Compile personalized results
   - **Output**: CSV report (extensible to PDF, JSON, HTML in future)

---

## Data Models

### MongoDB Collections

#### Collection: `genotypes_of_interest`

**Schema Design**: Multi-source with version tracking

```javascript
{
  _id: ObjectId,
  rsid: "rs7412",                       // Unique SNP identifier (indexed, unique)
  chromosome: "19",                      // Chromosome number
  position: 45412079,                    // Base pair position (indexed with chromosome)
  gene: "APOE",                         // Associated gene (if applicable, indexed)

  // Multi-source architecture with version tracking
  sources: {
    "snpedia": {                        // Source name (lowercase)
      version: 1,                       // Version counter, incremented on each update
      last_updated: ISODate("2025-10-18T10:00:00Z"),
      data_complete: true,              // False if SNP/genotypes not found or incomplete
      url: "https://www.snpedia.com/index.php/rs7412",

      // Genotype-specific data from SNPedia
      genotypes: [
        {
          genotype: "CC",               // Genotype combination
          magnitude: 2.0,               // SNPedia magnitude (0-10 scale)
          repute: "good",               // good/bad/not set
          summary: "Normal Alzheimer's risk, potentially protective",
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
          magnitude: 3.0,
          repute: "bad",
          summary: "Increased Alzheimer's disease risk",
          page_url: "https://www.snpedia.com/index.php/rs7412(T;T)"
        }
      ],

      summary_text: "rs7412 is one of two SNPs in the APOE gene...",
      references: []                    // Scientific paper references (future)
    }
    // Future sources will be added here:
    // "clinvar": { version: 1, last_updated: ..., data: {...} }
    // "dbsnp": { version: 1, last_updated: ..., data: {...} }
    // "ensembl": { version: 1, last_updated: ..., data: {...} }
  },

  created_at: ISODate("2025-10-18T10:00:00Z"),
  updated_at: ISODate("2025-10-18T10:00:00Z")  // Updated on any source change (indexed)
}
```

**Key Features**:
- **Version Tracking**: Each source maintains independent version counter
- **Multi-Source**: Designed to accommodate multiple data sources (SNPedia, ClinVar, dbSNP, etc.)
- **Incomplete Data Handling**: `data_complete: false` flags partial/missing data
- **Temporal Tracking**: `last_updated` per source, `updated_at` for document
- **Flexible Schema**: Easy to add new sources without restructuring existing data

**Indexes**:
- `rsid`: Unique index (primary query field)
- `gene`: Non-unique index (search by gene)
- `chromosome + position`: Compound index (genomic position queries)
- `sources.snpedia.last_updated`: Index for staleness queries
- `sources.snpedia.data_complete`: Index for completeness filtering
- `updated_at`: Index for recent updates

**Version Update Logic**:
```javascript
// On re-fetch of existing RSID:
{
  $set: {
    "sources.snpedia": {
      version: existingVersion + 1,    // Increment version
      last_updated: new Date(),
      // ... new data ...
    },
    updated_at: new Date()
  }
}
```

#### Collection: `snp_analysis_results`

```javascript
{
  _id: ObjectId,
  user_id: "user123",                   // User identifier (optional)
  analysis_date: ISODate("2025-10-18"),
  upload_filename: "mysnps.txt",
  total_snps_uploaded: 500000,
  matched_snps: 150,                    // SNPs found in our database
  results: [
    {
      rsid: "rs1234567",
      user_genotype: "GA",
      trait: "Breast cancer risk",
      meaning: "Slightly increased risk",
      description: "Moderately elevated risk",
      impact: "medium",
      gene: "BRCA1"
    }
  ],
  export_formats: {
    csv: "path/to/export.csv",
    // Future: pdf, json, html
  },
  processing_time_ms: 1234
}
```

---

## Tech Stack & Infrastructure

### Core Technologies

| Component | Technology | Version | Purpose |
|-----------|-----------|---------|---------|
| Workflow Engine | n8n | Latest | Automation & orchestration |
| Database | MongoDB | 7.x | Data storage |
| Container | Docker | Latest | MongoDB containerization |
| Version Control | Git | - | Code & workflow versioning |

### Development Environment

- **n8n**: Running on `localhost` (default: `http://localhost:5678`)
- **MongoDB**: Running in Docker container
- **Node Version**: Compatible with n8n requirements

### External APIs (Potential)

For Workflow 1 (Genotype Manager), consider:
- **OpenSNP API**: Community-driven genetic data
- **dbSNP (NCBI)**: Official SNP database
- **ClinVar**: Clinical significance data
- **Ensembl REST API**: Genetic variation data
- **SNPedia**: Wiki-based SNP information

---

## Workflow Specifications

### Workflow 1: Genotype of Interest Manager

**File**: `workflows/genotype-manager.json`

**Status**: ✅ Implemented

**Trigger**: Webhook (POST) at `/webhook/genotype-manager`

**Input Format**:
```json
{
  "rsids": ["rs7412", "rs429358", "rs1815739"]
}
```

**Data Source**: SNPedia (https://www.snpedia.com) via MediaWiki API

**Nodes Flow** (15 nodes):
1. **Webhook Trigger** - Receive POST request with RSID array
2. **Validate Input** - Validate RSID format (rs\d+), filter invalid entries
3. **Split Out RSIDs** - Convert array to individual items
4. **Split in Batches** - Create batches of 5 for parallel processing
5. **Fetch Main RS Page** - Query SNPedia API for main SNP page
6. **Extract Genotype List** - Parse HTML to find genotype combinations (e.g., AA, AG, GG)
7. **Split Out Genotypes** - Process each genotype separately
8. **Fetch Genotype Pages** - Query SNPedia for each genotype's detailed page
9. **Parse Genotype Data** - Extract magnitude, repute, and summary from genotype pages
10. **Aggregate Genotypes** - Group all genotypes back to parent RSID
11. **Structure for MongoDB** - Format data with version tracking and source metadata
12. **MongoDB Upsert** - Insert new or update existing with version increment
13. **Aggregate Results** - Collect all processed RSIDs
14. **Create Summary Response** - Build response with success/failure counts
15. **Respond to Webhook** - Return JSON summary

**Key Features**:
- **Version Tracking**: Each source (SNPedia) has version counter, incremented on updates
- **Parallel Processing**: Batches of 5 RSIDs processed simultaneously
- **Incomplete Data Handling**: Stores partial data with `data_complete: false` flag
- **Error Resilience**: Handles missing SNPs, failed API calls gracefully
- **Detailed Extraction**: Magnitude (0-10), repute (good/bad), summaries for each genotype

**API Endpoints Used**:
- Main page: `https://bots.snpedia.com/api.php?action=parse&page=rs1234567&format=json&prop=text|wikitext`
- Genotype page: `https://bots.snpedia.com/api.php?action=parse&page=rs1234567(A;G)&format=json&prop=text|wikitext`

**Testing**: Run `./scripts/test-genotype-manager.sh` to test with sample RSIDs

**Documentation**: See `docs/snpedia-integration.md` for detailed API documentation

### Workflow 2: SNP Analyzer

**File**: `workflows/snp-analyzer.json`

**Trigger**: Webhook/File Upload

**Nodes Flow**:
1. **Webhook/Form Trigger** - Receive SNP dump file
2. **File Parser** - Read and parse SNP file (handle multiple formats)
3. **Data Validation** - Validate SNP data format
4. **Split SNPs** - Process in batches
5. **MongoDB Query** - Lookup each RSID in `genotypes_of_interest`
6. **Genotype Matcher** - Match user genotype with stored meanings
7. **Results Aggregator** - Compile all matches
8. **CSV Generator** - Create CSV export
9. **MongoDB Insert** - Store analysis results
10. **Response** - Return CSV file to user

**Configuration**:
- Support MyHeritage SNP dump format (MHv1.0) as primary format
- Efficient batch querying
- Progress tracking for large files (500k+ SNPs)
- Error handling for malformed data
- Metadata extraction from file headers

### Workflow 3: Ensembl Enrichment Pipeline

**File**: `workflows/enrichment-ensembl.json`

**Status**: ✅ Implemented

**Trigger**: Manual (Execute Workflow button in n8n UI)

**Purpose**: Enrich existing MongoDB documents with Ensembl variant data as a second data source alongside SNPedia

**Data Source**: Ensembl REST API (https://rest.ensembl.org)

**Nodes Flow** (11 nodes):
1. **Manual Trigger** - User initiates workflow from n8n UI
2. **MongoDB: Read Documents** - Fetch documents WITHOUT `sources.ensembl` field
3. **Check if Empty** - Validate if documents found, exit gracefully if none
4. **Split Out Documents** - Process each document individually
5. **Preserve Document Data** - Extract RSID and document ID before API call
6. **Fetch Ensembl Data** - Query Ensembl REST API for variant information
7. **Parse Ensembl Response** - Extract alleles, clinical significance, consequences
8. **Structure for MongoDB** - Create Ensembl source object with version tracking
9. **MongoDB: Update Document** - Update `sources.ensembl` using `$set` operator
10. **Aggregate Results** - Collect processing statistics
11. **Create Summary** - Generate execution report

**Key Features**:
- **Selective Processing**: Only processes documents missing Ensembl data
- **Preserves Existing Sources**: Uses `$set` to add Ensembl without affecting SNPedia
- **Version Tracking**: Ensembl source has version counter for updates
- **Data Completeness Flags**: Marks `data_complete: false` on API failures
- **Error Resilience**: Continues processing on individual failures
- **Idempotent**: Safe to run multiple times
- **Severity Classification**: Automatic phenotype association classification based on p-value and effect size
- **Comprehensive Data Capture**: Extracts all available Ensembl fields (variant class, location, alleles, frequencies, phenotypes)
- **Organized Phenotypes**: Groups associations by severity level for quick filtering

**Data Structure**:
```javascript
{
  "ensembl": {
    "version": 1,
    "last_updated": "2025-10-18T21:00:00.000Z",
    "data_complete": true,
    "url": "https://rest.ensembl.org/variation/human/rs7412",

    // Variant metadata
    "variant_class": "SNP",
    "most_severe_consequence": "missense_variant",
    "ambiguity": "Y",
    "synonyms": ["VCV000441265", "RCV000019454", ...],

    // Genomic location
    "location": {
      "chromosome": "19",
      "position": 44908822,
      "start": 44908822,
      "end": 44908822,
      "strand": 1,
      "assembly": "GRCh38",
      "coord_system": "chromosome",
      "location_string": "19:44908822-44908822"
    },

    // Allele information
    "alleles": {
      "reference": "C",
      "alternate": "T",
      "ancestral": "C",
      "allele_string": "C/T"
    },

    // Population frequencies
    "frequencies": {
      "MAF": 0.08,
      "minor_allele": "T"
    },

    // Clinical significance (null if not present)
    "clinical_significance": ["pathogenic", "risk factor"] || null,

    // Phenotype associations with severity classification
    "phenotypes": {
      // All phenotypes with severity data
      "all": [
        {
          "trait": "Diastolic blood pressure",
          "risk_allele": "G",
          "beta_coefficient": 0.2164,              // Numeric value extracted
          "beta_unit": "0.2164 unit increase",     // Original string
          "pvalue": 7.00e-46,
          "study": "PMID:38689001",
          "genes": "AGT",
          "source": "NHGRI-EBI GWAS catalog",
          "ontology_accessions": ["EFO:0006336", "EFO:0006945"],

          // Automatic severity classification
          "severity": {
            "level": 1,                            // 1-5 scale
            "label": "Very high",
            "confidence": "Extremely significant",
            "effect_category": "Large",
            "rationale": "p < 1e-20 AND |β| >= 0.2"
          }
        }
        // ... more phenotypes
      ],

      // Phenotypes organized by severity level
      "by_severity": {
        "level_1": [...],  // Very high confidence
        "level_2": [...],  // High confidence
        "level_3": [...],  // Moderate confidence
        "level_4": [...],  // Low confidence
        "level_5": [...]   // Very low / uncertain
      },

      // Summary statistics
      "summary": {
        "total_count": 150,
        "very_high_confidence": 12,    // Level 1
        "high_confidence": 33,          // Level 2
        "moderate_confidence": 60,      // Level 3
        "low_confidence": 35,           // Level 4
        "very_low_confidence": 10       // Level 5
      }
    },

    "summary_text": "missense variant, 150 phenotype associations",
    "references": []
  }
}
```

**Severity Classification Logic**:

| Level | Label | P-value | Effect Size (|β|) | Interpretation |
|-------|-------|---------|-------------------|----------------|
| **1** | Very high | p < 1e-20 | β ≥ 0.2 | Extremely significant, large effect |
| **2** | High | 1e-20 < p ≤ 1e-10 | β ≥ 0.1 | Very significant, moderate to large effect |
| **3** | Moderate | 1e-10 < p ≤ 1e-6 | β ≥ 0.05 | Significant, small to moderate effect |
| **4** | Low | 1e-6 < p ≤ 1e-3 | β ≥ 0.02 | Possibly significant, small effect |
| **5** | Very low | p > 1e-3 | β < 0.02 | Uncertain or very small effect |

**API Endpoint Used**:
- Main endpoint: `https://rest.ensembl.org/variation/human/{rsid}?content-type=application/json`
- Rate limit: 15 requests per second (automatically respected)
- Authentication: None required (free public API)

**Testing**: Execute workflow manually from n8n UI, check MongoDB for updated documents

**Documentation**: See `docs/ensembl-integration.md` for detailed Ensembl API documentation

**Comparison with SNPedia**:
- **SNPedia**: Genotype-specific meanings (AA, AG, GG interpretations)
- **Ensembl**: Variant-level annotations (clinical significance, consequences, frequencies)
- **Complementary**: SNPedia for personal genomics context, Ensembl for clinical/research data

---

## File Format Standards

### Input: SNP Dump File

**Primary Format: MyHeritage (MHv1.0)**

The system is designed to work with MyHeritage SNP dump files. The format structure:

```
##fileformat=MyHeritage
##format=MHv1.0
##chip=GSA
##timestamp=2025-10-14 08:07:11 UTC
##reference=build37
# RSID,CHROMOSOME,POSITION,RESULT
"rs547237130","1","72526","AA"
"rs4477212","1","82154","AG"
"rs3094315","1","752566","GG"
```

**Format Specifications**:
- **Header Lines**: Start with `##` and contain metadata (fileformat, chip type, timestamp, reference genome build)
- **Column Headers**: Start with `#` followed by comma-separated column names
- **Data Rows**: CSV format with quoted values
  - `RSID`: SNP identifier (e.g., "rs547237130")
  - `CHROMOSOME`: Chromosome number (e.g., "1", "2", "X", "Y", "MT")
  - `POSITION`: Base pair position on the chromosome
  - `RESULT`: Genotype result (e.g., "AA", "AG", "GG", "CT", etc.)

**Parser Requirements**:
- Skip lines starting with `##` (metadata)
- Parse column headers from line starting with `#`
- Parse CSV data with quoted fields
- Handle standard genotype notations (AA, AG, GG, AC, AT, etc.)
- Support "--" or "00" for no-calls/missing data

### Output: Analysis Results (CSV)

```
RSID,Gene,Trait,Your Genotype,Meaning,Description,Impact Level,Sources
rs1234567,BRCA1,Breast cancer risk,GA,Slightly increased risk,Moderately elevated risk,medium,"PubMed Study (https://...)"
```

---

## Development Guidelines

### Code Quality Standards

1. **Clean Code**
   - Use descriptive node names in n8n workflows
   - Comment complex logic
   - Keep workflows modular and reusable
   - Follow n8n best practices

2. **Version Control**
   - Commit workflow JSON files with meaningful messages
   - Document all changes in git history
   - Tag releases for production versions
   - Never commit sensitive credentials

3. **Documentation**
   - Keep CLAUDE.md updated with business rules
   - Document each workflow's purpose and flow
   - Maintain README for setup instructions
   - Add inline comments for complex transformations

4. **Error Handling**
   - Implement try-catch nodes in workflows
   - Log errors to MongoDB or file
   - Provide user-friendly error messages
   - Implement retry logic for API failures

### Project Structure

```
snp-n8n/
├── .git/
├── .serena/                      # Serena MCP configuration
├── workflows/
│   ├── genotype-manager.json     # Workflow 1: SNPedia data collection
│   ├── enrichment-ensembl.json   # Workflow 3: Ensembl enrichment
│   └── snp-analyzer.json         # Workflow 2: User SNP analysis (planned)
├── docker/
│   └── docker-compose.yml        # MongoDB setup
├── docs/
│   ├── snpedia-integration.md    # SNPedia API documentation
│   ├── ensembl-integration.md    # Ensembl API documentation
│   ├── cancer-snps-import.md     # Cancer SNPs import guide
│   └── workflow-diagrams/
├── scripts/
│   ├── test-genotype-manager.sh  # Test SNPedia workflow
│   ├── import-cancer-snps.sh     # Import 152 cancer-related SNPs
│   └── sample-data/              # Test SNP files
├── CLAUDE.md                     # This file - business rules & architecture
└── README.md                     # Setup and usage instructions
```

---

## MongoDB Setup

### Docker Configuration

**Container Name**: `snp-mongodb`
**Port**: `27017` (default)
**Database**: `snp_analysis`
**Collections**:
- `genotypes_of_interest`
- `snp_analysis_results`

### Indexes (for performance)

```javascript
// genotypes_of_interest
db.genotypes_of_interest.createIndex({ rsid: 1 }, { unique: true })
db.genotypes_of_interest.createIndex({ gene: 1 })
db.genotypes_of_interest.createIndex({ trait: 1 })

// snp_analysis_results
db.snp_analysis_results.createIndex({ user_id: 1 })
db.snp_analysis_results.createIndex({ analysis_date: -1 })
```

---

## Security & Privacy Considerations

1. **Genetic Data Privacy**
   - Genetic data is highly sensitive
   - Implement user consent mechanisms
   - Consider data retention policies
   - Anonymize data where possible

2. **Access Control**
   - Secure n8n instance (authentication)
   - Secure MongoDB (authentication required)
   - Use environment variables for credentials
   - Never commit secrets to git

3. **Data Handling**
   - Process data in-memory when possible
   - Clean up temporary files
   - Implement GDPR compliance if applicable

---

## Future Enhancements

### Phase 1 (Current)
- ✅ Core workflow implementation
- ✅ MongoDB integration
- ✅ CSV export

### Phase 2 (Planned)
- PDF report generation with visualizations
- JSON API endpoint for programmatic access
- HTML interactive report
- Email notification with results

### Phase 3 (Future)
- User authentication system
- Historical analysis tracking
- Comparison with population averages
- Integration with more scientific databases
- Machine learning for trait prediction

---

## Key Business Rules

1. **RSID Uniqueness**: Each RSID must be unique in the `genotypes_of_interest` collection
2. **Genotype Completeness**: All possible genotype combinations should be documented
3. **Source Attribution**: All data must reference scientific sources
4. **Data Freshness**: Genotype data should be periodically reviewed and updated
5. **User Privacy**: User SNP data should not be stored permanently without consent
6. **Format Flexibility**: Support multiple SNP dump file formats
7. **Error Transparency**: Clearly communicate parsing/matching errors to users
8. **Batch Processing**: Handle large SNP dumps efficiently (500k+ SNPs)

---

## Development Workflow

1. **Setup Environment**
   - Start MongoDB via Docker
   - Start n8n locally
   - Configure database connection

2. **Develop Workflows**
   - Use n8n-mcp for workflow development
   - Test with sample data
   - Export workflow JSON

3. **Version Control**
   - Commit workflow JSON files
   - Update documentation
   - Tag releases

4. **Testing**
   - Unit test individual nodes
   - Integration test full workflows
   - Test with real SNP dump samples

5. **Deployment**
   - Deploy to production n8n instance
   - Configure production MongoDB
   - Set up monitoring

---

## Notes & Decisions

- **MCP Usage**: Always use serena-mcp and n8n-mcp for optimized development
- **API Selection**: TBD - Need to evaluate which SNP API to use for Workflow 1
- **File Size Limits**: Consider streaming for very large SNP dumps (>1GB)
- **Caching**: Implement caching for frequently queried RSIDs

---

## n8n-mcp Best Practices

### Critical Rules

**Rule 1: Local Files are Source of Truth**
- ALWAYS edit local workflow files first (`workflows/*.json`)
- Propagate changes to n8n using MCP tools
- Never edit directly in n8n UI without syncing back to local files

**Rule 2: NEVER Delete Workflows from n8n**
- ⛔ **NEVER use `n8n_delete_workflow`**
- ⛔ **NEVER delete workflows from n8n UI**
- ✅ **ALWAYS update existing workflows** using import or partial update
- Reason: Preserves workflow IDs, execution history, and prevents breaking webhook URLs

### Import/Export Workflow

**Best Method: Use n8n CLI for Import**
```bash
# Import workflow from local file
npx n8n import:workflow --input=workflows/genotype-manager.json

# Activate workflow
npx n8n update:workflow --id=<workflow-id> --active=true
```

**Important**:
- Workflow JSON must include `"active": true` field for import to work
- If n8n is running, activation changes may not take effect immediately
- n8n may need restart or UI activation for webhooks to register

### MCP Tool Usage

**Reading Workflows**:
```javascript
// Get workflow details
n8n_get_workflow({ id: "workflow-id" })

// List all workflows
n8n_list_workflows({ limit: 10 })

// Get workflow structure only (no parameter details)
n8n_get_workflow_structure({ id: "workflow-id" })
```

**Creating Workflows**:
```javascript
// AVOID using n8n_create_workflow directly - complex parameter structure
// PREFERRED: Use n8n CLI import instead
npx n8n import:workflow --input=workflows/your-workflow.json
```

**Updating Workflows**:
```javascript
// For simple updates (name, active status)
n8n_update_partial_workflow({
  id: "workflow-id",
  operations: [
    { type: "updateName", name: "New Name" },
    { type: "updateSettings", settings: { active: true } }
  ]
})

// For complex changes (node edits, connection changes)
// PREFERRED: Edit local file and re-import via CLI
```

**Deleting Workflows**:
```javascript
n8n_delete_workflow({ id: "workflow-id" })
```

### Execution Monitoring

**Check Execution Results**:
```javascript
// List recent executions
n8n_list_executions({
  workflowId: "workflow-id",
  limit: 5
})

// Get execution details with smart filtering
// ALWAYS start with preview mode to check data size
n8n_get_execution({
  id: "execution-id",
  mode: "preview"  // preview | summary | filtered | full
})

// After preview, use filtered mode for specific nodes
n8n_get_execution({
  id: "execution-id",
  mode: "filtered",
  nodeNames: ["Split Out Genotypes", "Fetch and Parse Genotype Pages"],
  itemsLimit: 5
})
```

### Debugging Failed Workflows

**Step-by-step debugging process**:
1. List recent executions with status filter
   ```javascript
   n8n_list_executions({ workflowId: "id", status: "error" })
   ```

2. Get execution preview to understand structure
   ```javascript
   n8n_get_execution({ id: "exec-id", mode: "preview" })
   ```

3. Examine specific failed nodes
   ```javascript
   n8n_get_execution({
     id: "exec-id",
     mode: "filtered",
     nodeNames: ["Failed Node Name"],
     itemsLimit: 2  // Keep small to avoid token limits
   })
   ```

4. Check data flow before and after failed node
   - Look at input vs output item counts
   - Verify data structure matches expectations
   - Check for undefined/null fields

### Common Pitfalls

**❌ Don't:**
- Use `n8n_create_workflow` with large workflow JSON - parameter encoding issues
- Use `n8n_update_full_workflow` for partial changes - error prone
- Fetch execution data with `mode: "full"` without checking preview first
- Edit workflows in n8n UI without syncing to local files
- Assume activation takes effect immediately when n8n is running

**✅ Do:**
- Use `npx n8n import:workflow` for creating/updating workflows
- Use `n8n_update_partial_workflow` for simple changes (name, active status)
- Always check `mode: "preview"` before fetching full execution data
- Edit local workflow files and re-import to n8n
- Use `n8n_get_workflow` to fetch current state before editing
- Test workflows with small datasets first
- Check execution results to verify data flow

### Data Flow Debugging

**Critical Pattern**: When using `splitOut` nodes, parent fields may be lost

**Example Issue**:
```javascript
// Before split: item.json has { rsid, chromosome, genotypes: [...] }
// After split: item.json has { genotype, genotypePage, rsid }
//              chromosome is LOST unless explicitly included in array items
```

**Solution**: Include all necessary parent metadata in array items before splitting
```javascript
// In node before split
genotypes.push({
  genotype: genotype,
  genotypePage: genotypePage,
  // Include parent metadata
  rsid: rsid,
  chromosome: chromosome,
  position: position,
  gene: gene
});
```

### Workflow Validation

**Before importing a workflow**:
```javascript
// Validate workflow structure
validate_workflow({
  workflow: workflowJson,
  options: {
    validateNodes: true,
    validateConnections: true,
    validateExpressions: true
  }
})
```

### Testing Webhooks

**Production webhook**: Requires workflow to be active
```bash
curl -X POST http://localhost:5678/webhook/your-path \
  -H "Content-Type: application/json" \
  -d '{"data": "value"}'
```

**Test webhook**: Works after clicking "Execute workflow" in UI
```bash
curl -X POST http://localhost:5678/webhook-test/your-path \
  -H "Content-Type: application/json" \
  -d '{"data": "value"}'
```

---

## Changelog

### 2025-10-19 - Workflow 3 Enhancement (Severity Classification & Comprehensive Data)
- ✅ **Phenotype Severity Classification**: Automatic classification of phenotype associations (Level 1-5) based on p-value and beta coefficient
- ✅ **Comprehensive Data Extraction**: Extract all Ensembl variant metadata (variant_class, ambiguity, synonyms)
- ✅ **Enhanced Genomic Location**: Full location details (chromosome, position, strand, assembly, coordinates)
- ✅ **Complete Allele Information**: Reference, alternate, ancestral alleles plus allele_string
- ✅ **Organized Phenotypes**: Group associations by severity level (`by_severity.level_1` through `level_5`)
- ✅ **Summary Statistics**: Automatic calculation of phenotype counts per severity level
- ✅ **Numeric Beta Extraction**: Parse numeric beta coefficient from string format
- ✅ **Null Handling**: Store null for missing clinical_significance instead of empty array
- ✅ **Enhanced Summary Text**: Include phenotype count in variant summary
- ✅ **Updated Documentation**: CLAUDE.md updated with severity classification logic table

**Severity Classification Thresholds**:
- Level 1: p < 1e-20 AND |β| ≥ 0.2 (Very high confidence, large effect)
- Level 2: p ≤ 1e-10 AND |β| ≥ 0.1 (High confidence, moderate to large effect)
- Level 3: p ≤ 1e-6 AND |β| ≥ 0.05 (Moderate confidence, small to moderate effect)
- Level 4: p ≤ 1e-3 AND |β| ≥ 0.02 (Low confidence, small effect)
- Level 5: p > 1e-3 OR |β| < 0.02 (Very low/uncertain)

### 2025-10-18 - Workflow 3 Implementation (Ensembl Enrichment)
- ✅ Implemented Ensembl Enrichment Pipeline workflow (11 nodes)
- ✅ Ensembl REST API integration for variant annotations
- ✅ Multi-source data architecture with SNPedia + Ensembl
- ✅ Selective processing (only documents without Ensembl data)
- ✅ Clinical significance and consequence annotations
- ✅ Allele information (reference, alternate, ancestral)
- ✅ Population frequency data (MAF, minor allele)
- ✅ Genomic location with GRCh38 coordinates
- ✅ Preserves existing sources using MongoDB `$set` operator
- ✅ Version tracking per data source
- ✅ Data completeness flags for error handling
- ✅ Created Ensembl integration documentation (`docs/ensembl-integration.md`)
- ✅ Manual trigger workflow (no webhook required)
- ✅ Idempotent design (safe to run multiple times)

### 2025-10-18 - Workflow 1 Implementation (SNPedia Integration)
- ✅ Implemented Genotype of Interest Manager workflow (15 nodes)
- ✅ SNPedia API integration via MediaWiki API
- ✅ Enhanced MongoDB schema with multi-source version tracking
- ✅ Parallel batch processing (5 concurrent requests)
- ✅ Magnitude and repute extraction from genotype pages
- ✅ Incomplete data handling with flags
- ✅ Created SNPedia integration documentation (`docs/snpedia-integration.md`)
- ✅ Created test script (`scripts/test-genotype-manager.sh`)
- ✅ Updated file format to MyHeritage (MHv1.0)
- ✅ MongoDB indexes optimized for multi-source queries

### 2025-10-18 - Initial Setup
- Project initialized
- CLAUDE.md created with comprehensive business rules
- Architecture designed for two-workflow system
- Data models defined for MongoDB collections
- always use n8n-mcp to read/update workflows.
- always update the workflow in local workflow files (as the source of truth), and propagate these updates to n8n using the MCP.