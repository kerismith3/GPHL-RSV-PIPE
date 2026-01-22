#!/usr/bin/env nextflow
// For AWS SageMaker

//Output Directory:
params.outdir = "s3://gphl-bioinformatics-output/rsv/validation/20241227_rsv_re-analysis/1679292/pubdir/"

//Input Directories and Files:
params.samplesheet = "/home/ec2-user/SageMaker/ks-scripts/20241227_rsv_k2_test.csv"

// Error Checking
if (!params.outdir) exit 1, "required parameter 'outdir' missing"
if (!params.samplesheet) exit 1, "required parameter 'samplesheet' missing"

process PIGZ {
    publishDir "${params.outdir}/${sampleId}/kraken2", mode: 'copy'
    input:
    tuple val(sampleId), path(fastq_1), path(fastq_2)
    output:
    tuple val(sampleId), path("*.gz"), emit: pigz

    script:
    """
    pigz -f -p ${task.cpus} ${fastq_1}
    pigz -f -p ${task.cpus} ${fastq_2}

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