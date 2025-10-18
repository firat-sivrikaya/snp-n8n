# Ensembl Integration Documentation

## Overview

This document describes the Ensembl enrichment workflow that automatically enhances SNP genotype data stored in MongoDB with comprehensive variant information from the Ensembl REST API.

**Workflow Name**: Ensembl Enrichment Pipeline
**File**: `workflows/enrichment-ensembl.json`
**Trigger**: Manual (Execute Workflow button in n8n UI)
**Created**: 2025-10-18

---

## Purpose

The Ensembl enrichment workflow adds a second data source to each RSID in the `genotypes_of_interest` collection. While SNPedia provides genotype-specific information (AA, AG, GG meanings), Ensembl provides:

- Clinical significance annotations
- Predicted consequences (missense, stop_gained, etc.)
- Allele information (reference, alternate, ancestral)
- Population frequency data
- Genomic location details

---

## Workflow Architecture

### Node Flow (11 nodes total)

1. **Manual Trigger** - User initiates the workflow from n8n UI
2. **MongoDB: Read Documents** - Fetches all documents WITHOUT `sources.ensembl` field
3. **Check if Empty** - Validates if documents were found, exits gracefully if none
4. **Split Out Documents** - Processes each MongoDB document individually
5. **Preserve Document Data** - Extracts RSID and document ID before API call
6. **Fetch Ensembl Data** - Queries Ensembl REST API for variant information
7. **Parse Ensembl Response** - Extracts and structures relevant data
8. **Structure for MongoDB** - Creates Ensembl source object with version tracking
9. **MongoDB: Update Document** - Updates MongoDB with new source data
10. **Aggregate Results** - Collects processing statistics
11. **Create Summary** - Generates execution report

### Node Diagram

```
[Manual Trigger] → [MongoDB Read] → [Check Empty] → [Split Documents]
    → [Preserve Data] → [Fetch Ensembl] → [Parse Response]
    → [Structure MongoDB] → [Update Document] → [Aggregate] → [Summary]
```

---

## Data Structure

### Ensembl Source Schema

Each document in MongoDB gets enhanced with the following structure:

```json
{
  "rsid": "rs7412",
  "chromosome": "19",
  "position": 45411941,
  "gene": "APOE",
  "sources": {
    "snpedia": {
      "version": 1,
      ...existing SNPedia data...
    },
    "ensembl": {
      "version": 1,
      "last_updated": "2025-10-18T21:00:00.000Z",
      "data_complete": true,
      "url": "https://rest.ensembl.org/variation/human/rs7412",
      "alleles": {
        "reference": "C",
        "alternate": "T",
        "ancestral": "C"
      },
      "clinical_significance": [
        "pathogenic",
        "risk factor",
        "association"
      ],
      "most_severe_consequence": "missense_variant",
      "location": {
        "chromosome": "19",
        "position": 45411941,
        "assembly": "GRCh38"
      },
      "frequencies": {
        "MAF": 0.08,
        "minor_allele": "T"
      },
      "summary_text": "Missense variant with pathogenic clinical significance",
      "references": []
    }
  },
  "updated_at": "2025-10-18T21:00:00.000Z"
}
```

### Key Fields Explained

#### `alleles`
- **reference**: The reference allele from the human reference genome
- **alternate**: The variant allele
- **ancestral**: The ancestral allele (evolutionary reference)

#### `clinical_significance`
Array of clinical annotations from ClinVar and other sources:
- `pathogenic` - Causes disease
- `likely pathogenic` - Probably causes disease
- `uncertain significance` - Unknown impact
- `likely benign` - Probably harmless
- `benign` - Harmless
- `risk factor` - Increases disease risk
- `protective` - Reduces disease risk
- `association` - Associated with trait/disease
- `drug response` - Affects medication response

#### `most_severe_consequence`
The most significant predicted effect:
- `stop_gained` - Creates premature stop codon
- `missense_variant` - Changes amino acid
- `synonymous_variant` - Silent mutation
- `splice_donor_variant` - Affects RNA splicing
- `frameshift_variant` - Shifts reading frame
- `intron_variant` - In non-coding region
- etc.

#### `location`
Genomic coordinates using GRCh38 (latest human genome assembly)

#### `frequencies`
- **MAF**: Minor Allele Frequency (population prevalence)
- **minor_allele**: Which allele is less common

---

## Ensembl REST API

### API Endpoint

**Base URL**: `https://rest.ensembl.org/variation/human/{rsid}`
**Format**: JSON
**Authentication**: None required (free public API)
**Rate Limit**: 15 requests per second
**Documentation**: https://rest.ensembl.org/documentation/info/variation_id

### Example Request

```bash
curl -H "Content-Type: application/json" \
  https://rest.ensembl.org/variation/human/rs7412
```

### Example Response (abbreviated)

```json
{
  "name": "rs7412",
  "most_severe_consequence": "missense_variant",
  "clinical_significance": ["pathogenic", "risk factor"],
  "mappings": [{
    "seq_region_name": "19",
    "start": 45411941,
    "allele_string": "C/T",
    "ancestral_allele": "C",
    "assembly_name": "GRCh38"
  }],
  "MAF": 0.08,
  "minor_allele": "T"
}
```

---

## Usage Instructions

### Running the Workflow

1. **Open n8n UI** in your browser (`http://localhost:5678`)
2. **Navigate to** "Ensembl Enrichment Pipeline" workflow
3. **Click "Execute Workflow"** button in the top toolbar
4. **Wait for completion** (progress shown in real-time)
5. **Review summary** in the final output node

### Expected Execution Time

- **Small dataset** (1-50 RSIDs): 10-60 seconds
- **Medium dataset** (50-200 RSIDs): 1-4 minutes
- **Large dataset** (200+ RSIDs): 4-10 minutes

Time depends on:
- Number of documents without Ensembl data
- Ensembl API response time
- Network latency

### What Gets Processed

The workflow automatically:
- ✅ Processes ONLY documents without `sources.ensembl` field
- ✅ Skips documents that already have Ensembl data
- ✅ Handles API failures gracefully (marks `data_complete: false`)
- ✅ Preserves existing sources (SNPedia, etc.)
- ✅ Updates `updated_at` timestamp

### Execution Summary

After completion, you'll see a summary like:

```json
{
  "success": true,
  "total_processed": 152,
  "complete": 148,
  "incomplete": 4,
  "rsids_processed": ["rs7412", "rs429358", ...],
  "timestamp": "2025-10-18T21:30:00.000Z",
  "message": "Ensembl enrichment completed: 152 documents processed"
}
```

---

## MongoDB Queries

### Check Enrichment Progress

```javascript
// Count documents with Ensembl data
db.genotypes_of_interest.countDocuments({"sources.ensembl": {$exists: true}})

// Count documents without Ensembl data (remaining)
db.genotypes_of_interest.countDocuments({"sources.ensembl": {$exists: false}})

// Check data completeness
db.genotypes_of_interest.countDocuments({"sources.ensembl.data_complete": true})
db.genotypes_of_interest.countDocuments({"sources.ensembl.data_complete": false})
```

### View Enriched Documents

```javascript
// Find a specific RSID with Ensembl data
db.genotypes_of_interest.findOne(
  {rsid: "rs7412"},
  {rsid: 1, sources: 1}
).pretty()

// Find all pathogenic variants
db.genotypes_of_interest.find({
  "sources.ensembl.clinical_significance": "pathogenic"
}, {rsid: 1, gene: 1, "sources.ensembl.clinical_significance": 1})

// Find stop-gained mutations
db.genotypes_of_interest.find({
  "sources.ensembl.most_severe_consequence": "stop_gained"
}, {rsid: 1, gene: 1})
```

---

## Error Handling

### Data Completeness Flags

The workflow sets `data_complete: false` in these cases:

1. **RSID not found** in Ensembl database
2. **API timeout** or connection failure
3. **Invalid response** from Ensembl API
4. **Missing critical fields** in API response

### Incomplete Data Example

```json
{
  "ensembl": {
    "version": 1,
    "last_updated": "2025-10-18T21:00:00.000Z",
    "data_complete": false,
    "url": "https://rest.ensembl.org/variation/human/rs9999999",
    "alleles": { "reference": null, "alternate": null, "ancestral": null },
    "clinical_significance": [],
    "most_severe_consequence": null,
    "location": { "chromosome": null, "position": null, "assembly": null },
    "frequencies": { "MAF": null, "minor_allele": null },
    "summary_text": null,
    "references": []
  }
}
```

### Retry Failed Enrichments

To retry documents with incomplete data:

```javascript
// Find documents with incomplete Ensembl data
db.genotypes_of_interest.updateMany(
  {"sources.ensembl.data_complete": false},
  {$unset: {"sources.ensembl": ""}}
)

// Then run the workflow again
```

---

## Comparison: SNPedia vs Ensembl

| Feature | SNPedia | Ensembl |
|---------|---------|---------|
| **Data Type** | Genotype-specific meanings | Variant-level annotations |
| **Structure** | `genotypes` array (AA, AG, GG) | `alleles` object (ref/alt) |
| **Clinical Data** | Magnitude + repute | clinical_significance array |
| **Consequences** | Implicit in summary | Explicit predictions |
| **Frequencies** | Not available | MAF + minor_allele |
| **Genome Assembly** | Not specified | GRCh38 coordinates |
| **Update Frequency** | Community-driven | Official genome annotations |

### When to Use Which Source

**Use SNPedia for:**
- User-friendly explanations
- Genotype-specific risk interpretations
- Community-curated associations
- Personal genomics context

**Use Ensembl for:**
- Clinical significance classifications
- Predicted molecular consequences
- Population frequency data
- Precise genomic coordinates
- Research-grade annotations

---

## Troubleshooting

### Workflow Not Finding Documents

**Problem**: Summary shows "No documents found without Ensembl data"

**Solutions**:
1. Check if documents exist: `db.genotypes_of_interest.countDocuments({})`
2. Check if all have Ensembl data: `db.genotypes_of_interest.countDocuments({"sources.ensembl": {$exists: true}})`
3. Manually remove Ensembl data from a test document to verify workflow works

### API Rate Limiting

**Problem**: Many incomplete results

**Solutions**:
1. Ensembl rate limit is 15 req/sec - workflow respects this automatically
2. Check Ensembl API status: https://rest.ensembl.org/
3. Wait a few minutes and retry
4. Check network connectivity

### MongoDB Connection Issues

**Problem**: Workflow fails at MongoDB nodes

**Solutions**:
1. Verify MongoDB is running: `docker ps | grep snp-mongodb`
2. Test connection: `docker exec -it snp-mongodb mongosh`
3. Check credentials in n8n workflow
4. Restart MongoDB container if needed

---

## Future Enhancements

### Planned Features

1. **Phenotype Associations**: Add detailed trait/disease associations
2. **Population Frequencies**: Expand to include 1000 Genomes, gnomAD data
3. **Transcript Impact**: Add per-transcript consequence predictions
4. **Publication References**: Link to relevant scientific papers
5. **Version Tracking**: Auto-update when Ensembl data changes

### Additional Data Sources

Following the same pattern, additional workflows can be created for:
- **ClinVar**: Clinical interpretations and pathogenicity
- **dbSNP**: Comprehensive SNP reference information
- **OpenSNP**: Community genotype frequencies
- **GWAS Catalog**: Trait associations from genome-wide studies

---

## Technical Notes

### Version Tracking

Each Ensembl source starts at `version: 1` and will increment on updates:
- Version increments when re-enriching existing RSIDs
- Allows tracking data staleness
- Enables data provenance

### MongoDB Update Strategy

The workflow uses `$set` operator to:
- Add `sources.ensembl` without affecting other sources
- Update document-level `updated_at` timestamp
- Preserve `created_at` timestamp
- Maintain existing data (SNPedia, etc.)

### Performance Considerations

- **Batch Processing**: Each RSID processed individually for error isolation
- **No Artificial Delays**: Workflow runs at full speed (within rate limits)
- **Selective Processing**: Only enriches documents missing Ensembl data
- **Idempotent**: Safe to run multiple times

---

## Related Documentation

- [SNPedia Integration](./snpedia-integration.md) - First data source
- [CLAUDE.md](../CLAUDE.md) - Overall project architecture
- [README.md](../README.md) - Setup and installation

---

## Changelog

### 2025-10-18 - Initial Implementation
- Created Ensembl enrichment workflow (11 nodes)
- Implemented version tracking for data sources
- Added data completeness flags
- Integrated with existing MongoDB schema
- Documented Ensembl REST API integration
- Tested with cancer-related SNPs dataset
