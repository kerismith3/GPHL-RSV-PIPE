#!/usr/bin/env nextflow
nextflow.enable.dsl = 2

process FASTV {
    tag "${sampleId}_${target}"
    publishDir "${params.outdir}/${sampleId}/fastv/${target}", mode: 'copy'

    input:
    tuple val(sampleId), path(read1), path(read2)
    val(target)
    path(kmer_input)
    val(use_collection_mode)
    path(genome_input)
    val(cov_threshold)
    val(depth_threshold)

    output:
    tuple val(sampleId), val(target), path("${sampleId}_${target}_fastv.html"), emit: html_report
    tuple val(sampleId), val(target), path("${sampleId}_${target}_fastv.json"), emit: json_report

    script:
    def kmer_arg = use_collection_mode ? "--kmer_collection ${kmer_input}" : "--kmer ${kmer_input}"
    def extra_args = task.ext.args ?: ""
    """
    fastv \\
        --in1 "${read1}" \\
        --in2 "${read2}" \\
        ${kmer_arg} \\
        --genomes "${genome_input}" \\
        --html "${sampleId}_${target}_fastv.html" \\
        --json "${sampleId}_${target}_fastv.json" \\
        --thread ${task.cpus} \\
        --positive_threshold ${cov_threshold} \\
        --depth_threshold ${depth_threshold} \\
        ${extra_args}
    """
}
