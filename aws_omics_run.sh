#!/bin/bash
set -euo pipefail

aws omics start-run \
  --workflow-id 1434942 \
  --workflow-version-name v3.5 \
  --role-arn arn:aws:iam::017042466771:role/DPHCustomOmicsServiceRole \
  --output-uri s3://gphl-bioinformatics-output/rsv/workflow_update_tests \
  --name "v3.5_test" \
  --engine-settings '{"profile": "healthomics_test"}' \
  --tags '{"dph_email":"keri.smith@dph.ga.gov"}' \
  --parameters '{
    "samplesheet": "s3://gphl-bioinformatics-input/rsv/samplesheets/samplesheet_3_test.csv",
    "k2_human": "s3://gphl-bioinformatics-input/kraken2_human/",
    "rsva_bed": "s3://gphl-bioinformatics-input/rsv/maloney_primers/RSVA.maloney.primer.bed",
    "rsvb_bed": "s3://gphl-bioinformatics-input/rsv/maloney_primers/RSVB.maloney.primer.bed",
    "rsva": "s3://gphl-bioinformatics-input/rsv/rsv_references/rsva/bwa_index/",
    "rsvb": "s3://gphl-bioinformatics-input/rsv/rsv_references/rsvb/",
    "multi_ref": "s3://gphl-bioinformatics-input/rsv/rsv_references/ref_rsvab.fasta",
    "fastv_rsva_genome": "s3://gphl-bioinformatics-input/rsv/rsv_references/rsva/bwa_index/ref_gisaid_rsva_EPI_ISL_412866.fasta",
    "fastv_rsvb_genome": "s3://gphl-bioinformatics-input/rsv/rsv_references/rsvb/ref_gisaid_rsvb_EPI_ISL_1653999.fasta",
    "fastv_rsva_kmer": "s3://gphl-bioinformatics-input/rsv/rabbitv/kmer_fasta/rsva_filtered_rsvbhg_kmer.fasta",
    "fastv_rsvb_kmer": "s3://gphl-bioinformatics-input/rsv/rabbitv/kmer_fasta/rsvb_filtered_rsvahg_kmer.fasta",
    "fastv_use_kmer_collection": false,
    "fastv_cov_threshold": 0.1,
    "fastv_depth_threshold": 500
  }'

# to check run status
# aws omics get-run --id 4832205 --query 'status'