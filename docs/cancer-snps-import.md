# Cancer-Related SNPs Import

## Overview

This document describes the import of cancer-related SNPs from Eupedia into the SNP Genotype Analysis System.

**Source**: [Eupedia Cancer-Related SNPs](https://www.eupedia.com/genetics/cancer_related_snp.shtml)
**Total SNPs**: 152 unique RSIDs
**Import Script**: `scripts/import-cancer-snps.sh`

## What These SNPs Represent

These SNPs are associated with various types of cancer risk, including but not limited to:
- Breast cancer
- Prostate cancer
- Colorectal cancer
- Lung cancer
- Melanoma
- Other cancer types

Each SNP may have different genotype combinations that indicate:
- Increased risk
- Decreased risk
- Normal/average risk

## Import Details

### Script Configuration

- **Batch Size**: 10 RSIDs per batch
- **Delay Between Batches**: 3 seconds
- **Total Batches**: 16 batches (15 batches of 10 + 1 batch of 2)
- **Estimated Runtime**: ~50 seconds (excluding SNPedia API response time)

### Usage

```bash
# Run the import script
./scripts/import-cancer-snps.sh

# Check progress in MongoDB
docker exec -it snp-mongodb mongosh -u snp_admin -p Safe\!23\!a --authenticationDatabase admin

# Query results
use snp_analysis
db.genotypes_of_interest.countDocuments()
db.genotypes_of_interest.find({"sources.snpedia.data_complete": true}).count()
```

## RSID List

The following 152 RSIDs are imported:

```
rs1015362, rs10380, rs1042522, rs1042638, rs1042838,
rs1045485, rs1047972, rs10486567, rs1049174, rs10492519,
rs10505477, rs10505483, rs1051730, rs1052133, rs10795668,
rs10896449, rs10993994, rs11083846, rs11571746, rs11571747,
rs11571833, rs1219648, rs12255372, rs1229984, rs12953717,
rs13149290, rs13281615, rs13387042, rs13397985, rs1408799,
rs1447295, rs144848, rs1545985, rs1571801, rs1573496,
rs162049, rs16260, rs16892766, rs16901979, rs16942,
rs17468277, rs17483466, rs17879961, rs1799944, rs1799950,
rs1799954, rs1799966, rs1800056, rs1800057, rs1800058,
rs1800562, rs1800629, rs1801131, rs1801133, rs1801270,
rs1801426, rs1801516, rs1801673, rs1805007, rs1805008,
rs1805009, rs1859962, rs1864010, rs2056116, rs2072797,
rs2074522, rs2107301, rs212090, rs2167270, rs2227311,
rs2227928, rs2227945, rs2238135, rs2273535, rs2279744,
rs2294008, rs2306536, rs2333227, rs2420946, rs251177,
rs2710646, rs2736098, rs2854344, rs2981582, rs2987983,
rs3092856, rs3132453, rs3176336, rs3218005, rs3218536,
rs3218695, rs3218707, rs34330, rs351855, rs361525,
rs36686, rs3731239, rs3802842, rs3803662, rs3817198,
rs3842, rs401681, rs4151620, rs4415084, rs4430796,
rs4444903, rs4464148, rs4624820, rs4633, rs4680,
rs4700485, rs4712653, rs4779584, rs4845618, rs4845622,
rs4911414, rs4939827, rs4986761, rs4986850, rs4987047,
rs4987117, rs4987945, rs521102, rs523349, rs5275,
rs5743815, rs5945572, rs608995, rs629242, rs664143,
rs6684439, rs672888, rs6939340, rs6983267, rs710521,
rs7176508, rs719725, rs7300972, rs735665, rs750749,
rs7538876, rs760805, rs7652331, rs766173, rs7797466,
rs7903146, rs801114, rs8034191, rs8192284, rs853360,
rs872071, rs889312, rs9230, rs9295536, rs9296925,
rs9370729, rs944289, rs9642880, rs965513, rs995030,
rs997669
```

## Expected Results

After running the import:

- All 152 RSIDs will be queried from SNPedia
- For each RSID found in SNPedia:
  - Main SNP page will be fetched (chromosome, position, gene, summary)
  - All genotype combinations will be extracted (e.g., AA, AG, GG)
  - Each genotype page will be fetched for magnitude, repute, and meaning
  - Data will be stored in MongoDB with version tracking

### Data Completeness

Some RSIDs may have `data_complete: false` if:
- The RSID doesn't exist in SNPedia
- The genotype pages are missing or incomplete
- The API call fails or times out

You can query complete vs incomplete data:

```javascript
// Complete data
db.genotypes_of_interest.find({"sources.snpedia.data_complete": true}).count()

// Incomplete data (needs review)
db.genotypes_of_interest.find({"sources.snpedia.data_complete": false})
```

## Notes

- The script includes retry logic and error handling
- Failed RSIDs can be re-imported individually using `test-genotype-manager.sh`
- SNPedia data may evolve - consider periodic re-imports to update data
- Version tracking in MongoDB allows tracking when data was last updated

## Next Steps

After import:
1. Verify data completeness in MongoDB
2. Review any incomplete entries
3. Update CLAUDE.md changelog with import details
4. Consider creating additional import scripts for other SNP categories (e.g., cardiovascular, neurological)
