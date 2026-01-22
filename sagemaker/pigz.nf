#!/usr/bin/env nextflow
// For AWS SageMaker

//Output Directory:
params.outdir = "s3://gphl-bioinformatics-output/iter/20250627_rsv_iter_sagemaker/"

//Input Directories and Files:
params.samplesheet = "s3://gphl-bioinformatics-input/rsv/RSV_WGS_Validation/20250613_RSV_LOD_02/samplesheet_20250621_test_bwa_selectref.csv"
params.threads = "16"

// Error Checking
if (!params.outdir) exit 1, "required parameter 'outdir' missing"
if (!params.samplesheet) exit 1, "required parameter 'samplesheet' missing"
if (!params.threads) exit 1, "required parameter 'threads' missing"

process PIGZ {
    publishDir "${params.outdir}", mode: 'copy'
    input:
    tuple val(sampleId), path(fastq_1), path(fastq_2)
    output:
    tuple val(sampleId), path("*.gz"), emit: pigz

    script:
    """
    pigz -p ${params.threads} ${fastq_1}
    pigz -p ${params.threads} ${fastq_2}

    """
}

workflow {


    // Parse samplesheet with Kraken2 filtered files
    // Expected format: sample,fastq_1,fastq_2
    k2_ch = Channel.fromPath(params.samplesheet)
        | splitCsv(header:true)
        | map { row ->
            def fastq_1 = file(row.fastq_1)
            def fastq_2 = file(row.fastq_2)
            tuple(row.sample, fastq_1, fastq_2)
        }

    // Compress each fastq file with pigz on each sample
    PIGZ( k2_ch )

}