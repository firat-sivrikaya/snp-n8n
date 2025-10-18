# SNP Genotype Analysis System

An automated SNP (Single Nucleotide Polymorphism) analysis system built with n8n workflows and MongoDB. This system allows users to upload their genetic data and receive personalized analysis based on scientifically-relevant genotypes of interest.

## Features

- **Genotype Database Management**: Automated workflow to research and catalog RSIDs with their genetic implications
- **Personal SNP Analysis**: Compare user genetic data against curated genotypes of interest
- **MyHeritage Format Support**: Built for MyHeritage SNP dump files (MHv1.0 format)
- **Exportable Reports**: Generate CSV reports (with PDF, JSON, HTML planned for future)
- **Privacy-focused**: Process data locally with secure MongoDB storage

## Architecture

The system consists of two main n8n workflows:

1. **Genotype of Interest Manager** (`workflows/genotype-manager.json`)
   - Accepts list of RSIDs to research
   - Queries scientific databases for genetic information
   - Stores curated data in MongoDB

2. **SNP Analyzer** (`workflows/snp-analyzer.json`)
   - Accepts user SNP dump files
   - Matches against genotypes of interest database
   - Generates personalized analysis reports

See [CLAUDE.md](./CLAUDE.md) for detailed architecture and business rules.

## Prerequisites

- **Docker** (for MongoDB)
- **n8n** (running locally or via Docker)
- **Git** (for version control)

## Quick Start

### 1. Clone the Repository

```bash
git clone <repository-url>
cd snp-n8n
```

### 2. Set Up Environment Variables

```bash
cp .env.example .env
# Edit .env and set your MongoDB password
nano .env
```

### 3. Start MongoDB

```bash
cd docker
docker-compose up -d
```

Verify MongoDB is running:
```bash
docker ps
docker logs snp-mongodb
```

### 4. Start n8n

If you don't have n8n installed:

```bash
# Install n8n globally
npm install -g n8n

# Or run with npx
npx n8n
```

n8n will be available at `http://localhost:5678`

### 5. Import Workflows

1. Open n8n in your browser: `http://localhost:5678`
2. Go to **Workflows** → **Import from File**
3. Import `workflows/genotype-manager.json`
4. Import `workflows/snp-analyzer.json`

### 6. Configure MongoDB Connection in n8n

For each workflow:
1. Open the workflow
2. Click on any MongoDB node
3. Create new credentials:
   - **Connection Type**: MongoDB Connection String
   - **Connection String**: Use the value from your `.env` file
   - Example: `mongodb://snp_admin:your_password@localhost:27017/snp_analysis?authSource=admin`

## Usage

### Managing Genotypes of Interest

**Workflow 1: Genotype of Interest Manager**

1. Open the Genotype Manager workflow in n8n
2. Click the manual trigger or send a POST request to the webhook with:
   ```json
   {
     "rsids": ["rs1234567", "rs2345678", "rs3456789"]
   }
   ```
3. The workflow will:
   - Research each RSID
   - Extract genotype meanings
   - Store in MongoDB `genotypes_of_interest` collection

### Analyzing User SNP Data

**Workflow 2: SNP Analyzer**

1. Prepare a SNP dump file (see format below)
2. Open the SNP Analyzer workflow in n8n
3. Trigger the workflow with your SNP file
4. Receive a CSV report with:
   - Matching RSIDs
   - Your genotypes
   - Genetic implications
   - Scientific explanations

### SNP File Format

Supported format: **MyHeritage (MHv1.0)**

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

The format includes:
- Metadata headers (lines starting with `##`)
- Column headers (line starting with `#`)
- CSV data with quoted fields (RSID, CHROMOSOME, POSITION, RESULT)

Sample file available at: `scripts/sample-data/sample-snp-dump.txt`

## Project Structure

```
snp-n8n/
├── workflows/              # n8n workflow JSON files
│   ├── genotype-manager.json
│   └── snp-analyzer.json
├── docker/                 # Docker configuration
│   ├── docker-compose.yml
│   └── mongo-init.js
├── scripts/
│   └── sample-data/        # Sample SNP files for testing
├── docs/                   # Additional documentation
├── .env.example           # Environment variables template
├── .gitignore
├── CLAUDE.md              # Business rules & architecture
└── README.md              # This file
```

## MongoDB Collections

### `genotypes_of_interest`

Stores curated SNP data with genetic implications:
```javascript
{
  rsid: "rs1234567",
  gene: "BRCA1",
  trait: "Breast cancer risk",
  genotypes: {
    "GG": { meaning: "Normal risk", impact: "low" },
    "GA": { meaning: "Slightly increased risk", impact: "medium" },
    "AA": { meaning: "Significantly increased risk", impact: "high" }
  },
  sources: [...]
}
```

### `snp_analysis_results`

Stores user analysis results:
```javascript
{
  user_id: "user123",
  analysis_date: ISODate("2025-10-18"),
  matched_snps: 150,
  results: [...],
  export_formats: { csv: "path/to/export.csv" }
}
```

## Development

### Testing with Sample Data

Use the provided sample SNP file:
```bash
cat scripts/sample-data/sample-snp-dump.txt
```

### Viewing MongoDB Data

```bash
# Connect to MongoDB
docker exec -it snp-mongodb mongosh -u snp_admin -p your_password --authenticationDatabase admin

# Use the database
use snp_analysis

# View genotypes
db.genotypes_of_interest.find().pretty()

# View analysis results
db.snp_analysis_results.find().pretty()
```

### Exporting Workflows

After making changes in n8n:
1. Open the workflow
2. Click the three dots (⋮) menu
3. Select **Download**
4. Save to the `workflows/` directory
5. Commit to git

### Version Control

```bash
# After modifying workflows, commit them
git add workflows/
git commit -m "Update: [description of changes]"
git push
```

## Security & Privacy

- **Genetic Data Sensitivity**: SNP data is highly personal. Handle with care.
- **Local Processing**: All data processing happens locally
- **No External Sharing**: Data is not sent to external services (except for RSID research)
- **Secure Storage**: MongoDB with authentication required
- **Environment Variables**: Never commit `.env` file with credentials

## Troubleshooting

### MongoDB Connection Issues

```bash
# Check if MongoDB is running
docker ps

# Check MongoDB logs
docker logs snp-mongodb

# Restart MongoDB
docker-compose restart
```

### n8n Can't Connect to MongoDB

- Verify the connection string in `.env`
- Check MongoDB credentials match docker-compose.yml
- Ensure MongoDB container is running on port 27017

### Workflow Import Fails

- Ensure you're using the latest version of n8n
- Check the JSON file is valid
- Try creating a new workflow and copying nodes manually

## Roadmap

- [ ] Phase 1: Core workflows and CSV export (Current)
- [ ] Phase 2: PDF reports with visualizations
- [ ] Phase 3: User authentication and historical tracking
- [ ] Phase 4: Machine learning for trait prediction

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Export updated workflow JSONs
5. Submit a pull request

## Resources

- [n8n Documentation](https://docs.n8n.io/)
- [MongoDB Documentation](https://docs.mongodb.com/)
- [dbSNP Database](https://www.ncbi.nlm.nih.gov/snp/)
- [SNPedia](https://www.snpedia.com/)

## License

[Specify your license]

## Disclaimer

This software is for educational and research purposes only. It should not be used as a substitute for professional genetic counseling or medical advice. Always consult with qualified healthcare professionals for genetic health concerns.

---

**Questions or Issues?** Check [CLAUDE.md](./CLAUDE.md) for detailed documentation or open an issue on GitHub.
