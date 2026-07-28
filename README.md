# GPHL-RSV-PIPE

<img width="1674" height="981" alt="RSV_pipeline" src="https://github.com/user-attachments/assets/5b05c5f4-afeb-4d69-ad95-575bd6afa249" />

## Introduction
GPHL-RSV-PIPE is a custom, in-house Nextflow pipeline built to detect and subtype respiratory syncytial virus (RSV) in clinical samples collected in the state of Georgia. Using Illumina short-read, paired-end sequencing data as input, it performs reference-based genome assembly, variant calling, and lineage classification for the purpose of routine pathogen genomic surveillance at the Georgia Public Health Laboratory. 
> ***Disclaimer*** Results are not CLIA compliant and are intended for research and public health surveillance purposes only. This pipeline and its outputs should not be used to prevent, diagnose, or treat any medical condition. 

## Prerequisites
What is needed to run GPHL-RSV-PIPE:
1. Install Docker
2. Install Nextflow
3. Create Samplesheet in .csv format with 3 columns
	- `sample`: unique identifier or name of sample
	- `fastq_1`: absolute or relative path to the gzipped forward read (`R1`) FASTQ file ending in `.fastq.gz`
	- `fastq_2`: absolute or relative path to the gzipped reverse read (`R2`) FASTQ file ending in `.fastq.gz`

	
	Example:
	```csv
	sample,fastq_1,fastq_2
	sample01,/path/to/sample01_R1.fastq.gz,/path/to/sample01_R2.fastq.gz
	sample02,/path/to/sample02_R1.fastq.gz,/path/to/sample02_R2.fastq.gz
	```
4. Download and extract [Kraken2 Human Database](https://zenodo.org/records/8339700)
	```k2_human
	wget https://zenodo.org/records/8339700/files/k2_Human_20230629.tar.gz?download=1
 	tar xzf k2_Human_20230629.tar.gz
	```

## Usage
To execute the pipeline, clone this repo and run the following command:
```
nextflow run main.nf \
	-c nextflow.config \
	--samplesheet <path/to/samplesheet.csv> \
	--k2_human <path/to/k2_human_db_directory/> \
	--rsva_bed assets/RSVA.maloney.primer.bed \
	--rsvb_bed assets/RSVB.maloney.primer.bed \
	--rsva assets/rsva_bwa_index/ \
	--rsvb assets/rsvb_bwa_index/ \
	--multi_ref assets/ref_rsvab.fasta \
	--fastv_rsva_genome assets/rsva_bwa_index/ref_gisaid_rsva_EPI_ISL_412866.fasta \
	--fastv_rsvb_genome assets/rsvb_bwa_index/ref_gisaid_rsvb_EPI_ISL_1653999.fasta \
	--fastv_rsva_kmer assets/rsva_kmer.fasta \
	--fastv_rsvb_kmer assets/rsvb_kmer.fasta \
	--fastv_use_kmer_collection <true or false> # default is false \
	--fastv_cov_threshold <decimal between 0.001 and 1.0> # default is 0.1 \
	--fastv_depth_threshold <integer between 1 and 1000> # default is 500 \
	--outdir <path/to/output_directory/>
```
