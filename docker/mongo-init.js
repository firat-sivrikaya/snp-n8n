// MongoDB initialization script
// This script runs when the MongoDB container is first created

db = db.getSiblingDB('snp_analysis');

// Create collections
db.createCollection('genotypes_of_interest');
db.createCollection('snp_analysis_results');

// Create indexes for performance
db.genotypes_of_interest.createIndex({ rsid: 1 }, { unique: true });
db.genotypes_of_interest.createIndex({ gene: 1 });
db.genotypes_of_interest.createIndex({ chromosome: 1, position: 1 });
db.genotypes_of_interest.createIndex({ 'sources.snpedia.last_updated': -1 });
db.genotypes_of_interest.createIndex({ 'sources.snpedia.data_complete': 1 });
db.genotypes_of_interest.createIndex({ updated_at: -1 });

db.snp_analysis_results.createIndex({ user_id: 1 });
db.snp_analysis_results.createIndex({ analysis_date: -1 });
db.snp_analysis_results.createIndex({ upload_filename: 1 });

print('SNP Analysis database initialized successfully');
print('Collections created: genotypes_of_interest, snp_analysis_results');
print('Indexes created for optimal query performance');
