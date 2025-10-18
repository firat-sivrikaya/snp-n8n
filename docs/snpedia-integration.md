# SNPedia Integration Documentation

## Overview

This document describes the integration with SNPedia (https://www.snpedia.com), a wiki-based database of SNPs (Single Nucleotide Polymorphisms) and their associated health and trait information.

## SNPedia API

### Base URL
```
https://bots.snpedia.com/api.php
```

### API Type
SNPedia uses the MediaWiki API, which is the same API system used by Wikipedia and other MediaWiki-based websites.

### Authentication
- **OAuth (Recommended)**: Create tokens at http://bots.snpedia.com/index.php/Special:OAuthConsumerRegistration
- **Legacy Login**: Still supported but OAuth is preferred
- **Anonymous Access**: Allowed for read-only operations (what we use)

## API Usage

### Fetching SNP Main Page

**Request:**
```http
GET https://bots.snpedia.com/api.php?action=parse&page=rs1234567&format=json&prop=text|wikitext
```

**Parameters:**
- `action=parse`: Parse wiki content
- `page=rs1234567`: The SNP identifier
- `format=json`: Response format
- `prop=text|wikitext`: Return both HTML and wikitext

**Response Structure:**
```json
{
  "parse": {
    "title": "rs1234567",
    "pageid": 12345,
    "text": {
      "*": "<div>...HTML content...</div>"
    },
    "wikitext": {
      "*": "{{rsnum\n|rsid=1234567\n|chromosome=1\n|position=12345678\n|gene=BRCA1\n..."
    }
  }
}
```

### Fetching Genotype Page

**Request:**
```http
GET https://bots.snpedia.com/api.php?action=parse&page=rs1234567(A;G)&format=json&prop=text|wikitext
```

**Response Structure:**
```json
{
  "parse": {
    "title": "rs1234567(A;G)",
    "text": {
      "*": "<div>...HTML content...</div>"
    },
    "wikitext": {
      "*": "{{Genotype\n|rsid=1234567\n|allele1=A\n|allele2=G\n|magnitude=3.5\n|repute=bad\n|summary=Slightly increased risk...\n..."
    }
  }
}
```

## Data Extraction

### From Main SNP Page

Extract the following data using regex patterns on the wikitext:

**Chromosome:**
```javascript
const chrMatch = wikitext.match(/chromosome\s*=\s*([\w\d]+)/i);
const chromosome = chrMatch ? chrMatch[1] : null;
```

**Position:**
```javascript
const posMatch = wikitext.match(/position\s*=\s*(\d+)/i);
const position = posMatch ? parseInt(posMatch[1]) : null;
```

**Gene:**
```javascript
const geneMatch = wikitext.match(/gene\s*=\s*([\w\d]+)/i);
const gene = geneMatch ? geneMatch[1] : null;
```

**Genotype Links:**
```javascript
const genotypePattern = new RegExp(`${rsid}\\(([A-Z]);([A-Z])\\)`, 'gi');
const genotypeMatches = [...htmlText.matchAll(genotypePattern)];
```

**Summary:**
```javascript
const summaryMatch = htmlText.match(/<p>([^<]+)<\/p>/);
const summary = summaryMatch ? summaryMatch[1].replace(/<[^>]+>/g, '').trim() : null;
```

### From Genotype Page

**Magnitude** (0-10 scale):
```javascript
const magMatch = wikitext.match(/magnitude\s*=\s*([+-]?\d+\.?\d*)/i);
const magnitude = magMatch ? parseFloat(magMatch[1]) : null;
```

**Repute** (good/bad/not set):
```javascript
const repMatch = wikitext.match(/repute\s*=\s*(good|bad)/i);
const repute = repMatch ? repMatch[1].toLowerCase() : 'not set';
```

**Summary:**
```javascript
const summaryMatch = htmlText.match(/<p>([^<]+)<\/p>/);
const summary = summaryMatch ? summaryMatch[1].replace(/<[^>]+>/g, '').trim() : null;
```

## SNPedia Data Structure

### Page Types

1. **SNP Pages** (e.g., rs1234567)
   - Main information about the SNP
   - Links to all genotype combinations
   - General description
   - References to scientific papers

2. **Genotype Pages** (e.g., rs1234567(A;G))
   - Specific to one genotype combination
   - Magnitude value (importance)
   - Repute value (good/bad)
   - Detailed explanation
   - Health implications

### Magnitude Scale

| Magnitude | Meaning |
|-----------|---------|
| 0 | Common genotype, no known health implications |
| 0.1 - 1 | Minor significance |
| 1 - 3 | Moderate significance |
| 3 - 5 | Significant |
| 5 - 7 | Highly significant |
| 7 - 10 | Extremely significant (often disease-causing) |

Magnitude > 3 is considered "probably interesting"

### Repute Values

- **Good** (shown in green): Beneficial trait or reduced disease risk
- **Bad** (shown in red): Harmful trait or increased disease risk
- **Not Set** (shown in gray): Neutral or unknown impact

## Rate Limiting

SNPedia doesn't publish official rate limits, but best practices:

- **Batch Size**: 5 concurrent requests (implemented in our workflow)
- **Delay**: Small delay between batches if needed
- **Retry Logic**: Implement exponential backoff for failed requests
- **Caching**: Cache results to avoid duplicate requests

## Error Handling

### Missing SNP
When a SNP doesn't exist in SNPedia:
```json
{
  "error": {
    "code": "missingtitle",
    "info": "The page you specified doesn't exist"
  }
}
```

**Our handling**: Store with `data_complete: false`

### Missing Genotype Page
When a genotype page doesn't exist:
- Store genotype with null magnitude/repute
- Mark as incomplete but keep partial data

### API Errors
- **Timeout**: Retry with exponential backoff (3 attempts)
- **500 errors**: Retry after delay
- **Network errors**: Log and mark as incomplete

## Version Tracking

Our implementation tracks SNPedia data versions:

```javascript
{
  sources: {
    snpedia: {
      version: 1,  // Incremented on each update
      last_updated: ISODate("2025-10-18"),
      data_complete: true,
      // ... data fields
    }
  }
}
```

When re-fetching an existing RSID:
1. Increment `version` counter
2. Update `last_updated` timestamp
3. Replace all data fields
4. Keep version history for auditing

## Example Workflow

1. **Input**: `["rs7412", "rs429358"]`

2. **For each RSID**:
   - Fetch main page: `https://bots.snpedia.com/api.php?action=parse&page=rs7412&format=json`
   - Extract: chromosome, position, gene, genotype list
   - For each genotype (e.g., C;C, C;T, T;T):
     - Fetch genotype page
     - Extract: magnitude, repute, summary
   - Aggregate all genotypes

3. **Store in MongoDB**:
   ```javascript
   {
     rsid: "rs7412",
     chromosome: "19",
     position: 45412079,
     gene: "APOE",
     sources: {
       snpedia: {
         version: 1,
         genotypes: [
           {genotype: "CC", magnitude: 2, repute: "good", ...},
           {genotype: "CT", magnitude: 0, repute: "not set", ...},
           {genotype: "TT", magnitude: 3, repute: "bad", ...}
         ]
       }
     }
   }
   ```

## Testing SNPedia Integration

### Test RSIDs

Well-documented SNPs for testing:

| RSID | Gene | Description |
|------|------|-------------|
| rs7412 | APOE | Alzheimer's disease risk |
| rs429358 | APOE | Alzheimer's disease risk |
| rs1815739 | ACTN3 | Athletic performance |
| rs4420638 | APOC1 | Alzheimer's disease |
| rs6152 | ANDROGEN RECEPTOR | Hair loss |

### Test Request (cURL)

```bash
# Fetch SNP main page
curl "https://bots.snpedia.com/api.php?action=parse&page=rs7412&format=json&prop=text|wikitext"

# Fetch genotype page
curl "https://bots.snpedia.com/api.php?action=parse&page=rs7412(C;T)&format=json&prop=text|wikitext"
```

### Expected Success Response

```json
{
  "success": true,
  "total_processed": 2,
  "complete": 2,
  "incomplete": 0,
  "rsids_processed": ["rs7412", "rs429358"],
  "timestamp": "2025-10-18T10:00:00.000Z"
}
```

## Troubleshooting

### SNP Not Found
**Symptom**: `error: "SNP not found in SNPedia"`
**Cause**: RSID doesn't exist in SNPedia
**Solution**: Stored with `data_complete: false`, check dbSNP or other sources

### No Genotypes Extracted
**Symptom**: `genotypes: []`
**Cause**: Page exists but no genotype combinations documented
**Solution**: SNPedia might have minimal info, mark as incomplete

### Timeout Errors
**Symptom**: HTTP request timeout
**Cause**: SNPedia slow response or network issues
**Solution**: Increase timeout value (currently 30s), implement retry logic

### Rate Limiting
**Symptom**: Multiple requests failing
**Cause**: Too many concurrent requests
**Solution**: Reduce batch size, add delays between batches

## Future Enhancements

1. **OAuth Integration**: For write operations or higher rate limits
2. **Caching Layer**: Redis cache for frequently accessed SNPs
3. **Parallel Sources**: Integrate ClinVar, dbSNP, Ensembl alongside SNPedia
4. **Incremental Updates**: Only fetch changed/new data
5. **Image Extraction**: Extract charts and diagrams from pages
6. **Reference Extraction**: Parse and structure scientific references

## References

- SNPedia Homepage: https://www.snpedia.com
- SNPedia API: https://bots.snpedia.com/api.php
- MediaWiki API Docs: https://www.mediawiki.org/wiki/API:Main_page
- SNPedia Bulk Access: https://www.snpedia.com/index.php/Bulk
- OAuth Registration: http://bots.snpedia.com/index.php/Special:OAuthConsumerRegistration
