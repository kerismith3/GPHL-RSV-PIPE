#!/usr/bin/env nextflow
nextflow.enable.dsl = 2

process MULTIQC {
    publishDir "${params.outdir}/multiqc", mode: 'copy'

    input:
    path(qc_files)

    output:
    path("multiqc_report.html")
    path("multiqc_report_data")

    script:
    """
    multiqc . -n multiqc_report --dirs --dirs-depth 1
    """
}
