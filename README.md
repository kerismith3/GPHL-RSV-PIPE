# GPHL-RSV-PIPE

![RSV-Page-3](https://github.com/user-attachments/assets/d2dd9dc8-56c7-4b07-892a-516e931456d7)


## Introduction
GPHL-RSV-PIPE is a custom, in-house Nextflow pipeline built to detect and subtype respiratory syncytial virus (RSV) in clinical samples collected in the state of Georgia. Using Illumina short-read, paired-end sequencing data as input, it performs reference-based genome assembly, variant calling, and lineage classification for the purpose of routine pathogen genomic surveillance at the Georgia Public Health Laboratory. 
> *Disclaimer* Results are not CLIA compliant and are intended for research and public health surveillance purposes only. This pipeline and its outputs should not be used to prevent, diagnose, or treat any medical condition. 

## Prerequisites
What is needed to run GPHL-RSV-PIPE:
1. Docker
2. Nextflow
3. Samplesheet in .csv format with 3 columns
	- `sample`: unique identifier or name of sample
	- `fastq_1`: absolute or relative path to the gzipped forward read (`R1`) FASTQ file ending in `.fastq.gz`
	- `fastq_2`: absolute or relative path to the gzipped reverse read (`R2`) FASTQ file ending in `.fastq.gz`
	> Example:
	```csv
	sample,fastq_1,fastq_2
	sample01,/path/to/sample01_R1.fastq.gz,/path/to/sample01_R2.fastq.gz
	sample02,/path/to/sample02_R1.fastq.gz,/path/to/sample02_R2.fastq.gz
	```
	
## Usage
To execute the pipeline, clone this repo and run the following command:
```
nextflow run main.nf \
	-c nextflow.config
	--samplesheet <path_to_samplesheet.csv>
```
