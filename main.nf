#!/usr/bin/env nextflow

nextflow.enable.dsl=2

include { INPUT_CHECK } from './modules/input_check.nf'
include { FASTV as FASTV_RSVA } from './modules/fastv.nf'
include { FASTV as FASTV_RSVB } from './modules/fastv.nf'
include { MULTIQC } from './modules/multiqc.nf'

//Output Directory:
params.outdir = ""

//Input Directories and Files:
params.samplesheet = ""
params.k2_human = ""
params.rsva_bed = ""
params.rsvb_bed = ""
params.rsva = ""
params.rsvb = ""
params.multi_ref = ""
params.fastv_rsva_genome = ""
params.fastv_rsvb_genome = ""
params.fastv_rsva_kmer = ""
params.fastv_rsvb_kmer = ""
params.fastv_use_kmer_collection = false
params.fastv_cov_threshold = 0.1
params.fastv_depth_threshold = 500

// Error Checking
if (!params.outdir) exit 1, "required parameter 'outdir' missing"
if (!params.samplesheet) exit 1, "required parameter 'samplesheet' missing"
if (!params.k2_human) exit 1, "required parameter 'k2_human' missing"
if (!params.rsva_bed) exit 1, "required parameter 'rsva_bed' missing"
if (!params.rsvb_bed) exit 1, "required parameter 'rsvb_bed' missing"
if (!params.rsva) exit 1, "required parameter 'rsva' missing"
if (!params.rsvb) exit 1, "required parameter 'rsvb' missing"
if (!params.fastv_rsva_genome) exit 1, "required parameter 'fastv_rsva_genome' missing"
if (!params.fastv_rsvb_genome) exit 1, "required parameter 'fastv_rsvb_genome' missing"
if (!params.fastv_rsva_kmer) exit 1, "required parameter 'fastv_rsva_kmer' missing"
if (!params.fastv_rsvb_kmer) exit 1, "required parameter 'fastv_rsvb_kmer' missing"
if (!(params.fastv_use_kmer_collection instanceof Boolean)) {
    exit 1, "Parameter 'fastv_use_kmer_collection' must be a boolean value (true or false), but got: '${params.fastv_use_kmer_collection}' (${params.fastv_use_kmer_collection.getClass()})"
}
if (!(params.fastv_cov_threshold instanceof Number) || params.fastv_cov_threshold < 0.001 || params.fastv_cov_threshold > 1.0) {
    exit 1, "Invalid 'fastv_cov_threshold': must be a decimal between 0.001 and 1.0 (got: ${params.fastv_cov_threshold})"
}
if (!(params.fastv_depth_threshold instanceof Integer) || params.fastv_depth_threshold < 1 || params.fastv_depth_threshold > 1000) {
    exit 1, "Invalid 'fastv_depth_threshold': must be an integer between 1 and 1000 (got: ${params.fastv_depth_threshold})"
}


process FASTQC {
    publishDir "${params.outdir}/${sampleId}/fastqc", mode: 'copy'
    input:
    tuple val(sampleId), path(read1), path(read2)
    output:
    path("${sampleId}_raw")

    script:
    """
    01_fastqc_raw.sh ${read1} ${read2} ${task.cpus}
    mkdir -p ${sampleId}_raw
    mv *_fastqc.html *_fastqc.zip ${sampleId}_raw/
    """
}

process FASTP {
    publishDir "${params.outdir}/${sampleId}/fastp", mode: 'copy'
    input:
    tuple val(sampleId), path(read1), path(read2)

    output:
    tuple val(sampleId), path("${read1.baseName}.trimmed.gz"), path("${read2.baseName}.trimmed.gz"), emit: trimmedReads
    path("${sampleId}_fastp.html"), emit: html
    path("${sampleId}_fastp.json"), emit: json

    script:
    """
    03_fastp_adaptertrim.sh ${task.cpus} \\
        ${read1} \\
        ${read2} \\
        ${read1.baseName}.trimmed.gz \\
        ${read2.baseName}.trimmed.gz \\
        ${sampleId}_fastp.json \\
        ${sampleId}_fastp.html
    """
}

process FASTQC_TRIMMED {
    publishDir "${params.outdir}/${sampleId}/fastqc", mode: 'copy'
    input:
    tuple val(sampleId), path(read1), path(read2)

    output:
    path("${sampleId}_trim")

    script:
    """
    04_fastqc_trim.sh ${read1} ${read2} ${task.cpus}
    mkdir -p ${sampleId}_trim
    mv *_fastqc.html *_fastqc.zip ${sampleId}_trim/
    """
}

process KRAKEN2_HUMAN {
    publishDir "${params.outdir}/${sampleId}/kraken2", mode: 'copy', pattern: "*_k2_human.txt"
    input:
    tuple val(sampleId), path(read1), path(read2)
    path(k2_human)

    output:
    path("${sampleId}_k2_human.txt"), emit: report
    tuple val(sampleId), path("${sampleId}_filtered_1.fastq"), path("${sampleId}_filtered_2.fastq"), path("${sampleId}_human_1.fastq"), path("${sampleId}_human_2.fastq"), emit: k2Reads
    
    script:
    """
    05_k2_human.sh ${read1} ${read2} ${k2_human} ${sampleId} ${task.cpus}
    """
}

process PIGZ {
    publishDir "${params.outdir}/${sampleId}/kraken2", mode: 'copy'
    input:
    tuple val(sampleId), path(filtered_1), path(filtered_2), path(human_1), path(human_2)

    output:
    path("${sampleId}_human_1.fastq.gz")
    path("${sampleId}_human_2.fastq.gz")
    tuple val(sampleId), path("${sampleId}_filtered_1.fastq.gz"), path("${sampleId}_filtered_2.fastq.gz"), emit: filteredReads

    script:
    """
    pigz -f -p ${task.cpus} ${filtered_1} ${filtered_2} ${human_1} ${human_2}
    """
}

process BBMAP_REF {
    publishDir "${params.outdir}/${sampleId}/bbmap", mode: 'copy'
    input:
    tuple val(sampleId), path(read1), path(read2)
    path(multi_ref)

    output:
    path("${sampleId}.bbmap_align.covstats.selected.tsv"), emit: covstats
    path("${sampleId}.bbmap.log")
    tuple val(sampleId), path("${sampleId}.selected_ref.txt"), emit: selectedRefTxt

    script:
    """
    06_bbmap_ref.sh ${multi_ref} ${read1} ${read2} ${sampleId} ${task.cpus} ${task.memory.toGiga()}

    # sort bbmap_align.covstats.tsv based on Plus_reads (column 7) in descending order
	head -1 ${sampleId}.bbmap_align.covstats.tsv > ${sampleId}.bbmap_align.covstats.temp.tsv
	awk 'NR>1' < ${sampleId}.bbmap_align.covstats.tsv | sort -t \$'\t' -nrk7 >> ${sampleId}.bbmap_align.covstats.temp.tsv
	mv ${sampleId}.bbmap_align.covstats.temp.tsv ${sampleId}.bbmap_align.covstats.selected.tsv

    # extract selected reference genome
    selected_ref=\$(awk 'NR==2 {print \$1}' ${sampleId}.bbmap_align.covstats.selected.tsv)
    echo \${selected_ref} > ${sampleId}.selected_ref.txt
    echo "Selected reference genome: \${selected_ref}"
    """    
}

process BWA_SAMTOOLS_IVAR {

    publishDir "${params.outdir}/${sampleId}/bam", mode: 'copy'

    input:
        tuple val(sampleId), path(read1), path(read2), path(selectedRefTxt)
        path(rsva)
        path(rsvb)
        path(rsva_bed)
        path(rsvb_bed)

    output:
        path("${sampleId}_ivartrim_sort.bam"), emit: bamTrimSort
        path("${sampleId}_ivartrim_sort.bam.bai"), emit: baiTrimSort
        path("${sampleId}_sort.flagstat"), emit: flagstat
        path("${sampleId}_sort.idxstats"), emit: idxstats
        val(sampleId), emit: sampleId
        tuple val(sampleId), path("${sampleId}_ivartrim_sort.bam"), emit: bamTrimSortTuple
        tuple val(sampleId), path("${sampleId}_ivartrim_sort.bam"), path("${sampleId}_ivartrim_sort.bam.bai"), emit: bambaiTuple
        
    script:
    """
    selected_ref=\$(cat ${selectedRefTxt})

    if [ "\$selected_ref" == "EPI_ISL_412866" ]; then
        index="${rsva}"
        primers_bed="${rsva_bed}"
    elif [ "\$selected_ref" == "EPI_ISL_1653999" ]; then
        index="${rsvb}"
        primers_bed="${rsvb_bed}"
    else
        echo "Unknown reference: \$selected_ref"
        exit 1
    fi

    INDEX=\$(find -L "\$index/" -name "*.amb" | sed 's/\\.amb\$//')

    08a_bwa_samtools_ivar.sh \\
        ${read1} \\
        ${read2} \\
        "\$INDEX" \\
        \$primers_bed \\
        ${sampleId} \\
        ${task.cpus}
    """
}

process MOSDEPTH {
    publishDir "${params.outdir}/${sampleId}/cov_depth", mode: 'copy'
    input:
    tuple val(sampleId), path(trim_sort_bam), path(trim_sort_bai)
    
    output:
    val(sampleId), emit: sampleId
    path("${sampleId}_mosdepth_500"), emit: mosdepth_500
    path("${sampleId}_mosdepth_1"), emit: mosdepth_1

    script:
    """
    10a_mosdepth_coverage.sh ${trim_sort_bam} ${sampleId}_mosdepth500 500 ${task.cpus} 5,10,20,30,50,100,500,1000
    mkdir -p ${sampleId}_mosdepth_500
    mv ${sampleId}_mosdepth500* ${sampleId}_mosdepth_500

    # adding per-base coverage output
    10a_mosdepth_coverage.sh ${trim_sort_bam} ${sampleId}_mosdepth1 1 ${task.cpus} 5,10,20,30,50,100,500,1000
    mkdir -p ${sampleId}_mosdepth_1
    mv ${sampleId}_mosdepth1* ${sampleId}_mosdepth_1
    """
}

process SAM_COV {
    publishDir "${params.outdir}/${sampleId}/cov_depth", mode: 'copy'
    input:
    tuple val(sampleId), path(trim_sort_bam)

    output:
    val(sampleId), emit: sampleId
    path("${sampleId}_samcov.txt")

    script:
    """
    10b_samtools_coverage.sh ${trim_sort_bam} ${sampleId}_samcov.txt
    """
}

process CONSENSUS {
    publishDir "${params.outdir}/${sampleId}/consensus", mode: 'copy'
    input:
    tuple val(sampleId), path(trim_sort_bam)

    output:
    val(sampleId), emit: sampleId
    path("${sampleId}_consensus.qual.txt")
    path("${sampleId}_consensus.fa")

    script:
    """
    11_ivar_consensus.sh ${trim_sort_bam} ${sampleId}_consensus
    """
}

process VC {
    publishDir "${params.outdir}/${sampleId}", mode: 'copy'
    input:
    tuple val(sampleId), path(trim_sort_bam), path(selectedRefTxt)
    path(rsva)
    path(rsvb)

    output:
    val(sampleId), emit: sampleId
    path("${sampleId}_vc.tsv")

    script:
    """
    selected_ref=`cat ${selectedRefTxt}`

    if [ "\${selected_ref}" == "EPI_ISL_412866" ]; then
        index="${rsva}"
    elif [ "\${selected_ref}" == "EPI_ISL_1653999" ]; then
        index="${rsvb}"
    else
        echo "Unknown reference: \$selected_ref"
        exit 1
    fi

    INDEX=`find -L \${index}/ -name "*.amb" | sed 's/\\.amb\$//'`
    12_ivar_vc.sh \${INDEX} ${trim_sort_bam} ${sampleId}_vc
    """
}

workflow {

    k2_human_ch = Channel.fromPath(params.k2_human)
    rsva_bed_ch = Channel.fromPath(params.rsva_bed)
    rsvb_bed_ch = Channel.fromPath(params.rsvb_bed)
    rsva_ch = Channel.fromPath(params.rsva)
    rsvb_ch = Channel.fromPath(params.rsvb)
    multi_ref_ch = Channel.fromPath(params.multi_ref)
    fastv_rsva_genome_ch = Channel.fromPath(params.fastv_rsva_genome)
    fastv_rsvb_genome_ch = Channel.fromPath(params.fastv_rsvb_genome)
    fastv_rsva_kmer_ch = Channel.fromPath(params.fastv_rsva_kmer)
    fastv_rsvb_kmer_ch = Channel.fromPath(params.fastv_rsvb_kmer)

    INPUT_CHECK()
    qc_ch = INPUT_CHECK.out.reads

    FASTQC( qc_ch )

    FASTP( qc_ch )
    
    FASTQC_TRIMMED( FASTP.out.trimmedReads )

    KRAKEN2_HUMAN( FASTP.out.trimmedReads, k2_human_ch.first() )

    PIGZ( KRAKEN2_HUMAN.out.k2Reads )

    // Run fastv RSVA/RSVB detection on the host-filtered reads.
    // Separate process aliases so both run concurrently, scheduled independently by Nextflow.
    FASTV_RSVA(
        PIGZ.out.filteredReads,
        'rsva',
        fastv_rsva_kmer_ch.first(),
        params.fastv_use_kmer_collection,
        fastv_rsva_genome_ch.first(),
        params.fastv_cov_threshold,
        params.fastv_depth_threshold
    )

    FASTV_RSVB(
        PIGZ.out.filteredReads,
        'rsvb',
        fastv_rsvb_kmer_ch.first(),
        params.fastv_use_kmer_collection,
        fastv_rsvb_genome_ch.first(),
        params.fastv_cov_threshold,
        params.fastv_depth_threshold
    )

    BBMAP_REF( PIGZ.out.filteredReads, multi_ref_ch.first() )
    
    // Join selectedRefTxt with Kraken2 outputs by sampleId

    bwa_input_ch = PIGZ.out.filteredReads
        .join( BBMAP_REF.out.selectedRefTxt, by: 0 ) // sampleId is at index 0 in both
        .map { sampleId, filtered_r1, filtered_r2, selectedRefTxt ->
            tuple(
                sampleId,
                filtered_r1,
                filtered_r2,
                selectedRefTxt
            )
        }

    BWA_SAMTOOLS_IVAR( bwa_input_ch, rsva_ch.first(), rsvb_ch.first(), rsva_bed_ch.first(), rsvb_bed_ch.first() )

    MOSDEPTH( BWA_SAMTOOLS_IVAR.out.bambaiTuple )

    SAM_COV( BWA_SAMTOOLS_IVAR.out.bamTrimSortTuple )

    CONSENSUS( BWA_SAMTOOLS_IVAR.out.bamTrimSortTuple )

    vc_input_ch = BWA_SAMTOOLS_IVAR.out.bamTrimSortTuple
        .join( BBMAP_REF.out.selectedRefTxt, by: 0)
        .map { sampleId, bamTrimSort, selectedRefTxt ->
            tuple(
                sampleId,
                bamTrimSort,
                selectedRefTxt
            )
        }

    VC( vc_input_ch, rsva_ch.first(), rsvb_ch.first() )

    // Aggregate per-sample QC reports into one MultiQC run for the whole pipeline.
    multiqc_ch = FASTQC.out
        .mix( FASTQC_TRIMMED.out )
        .mix( FASTP.out.json )
        .mix( KRAKEN2_HUMAN.out.report )
        .mix( BBMAP_REF.out.covstats )
        .mix( BWA_SAMTOOLS_IVAR.out.flagstat )
        .mix( BWA_SAMTOOLS_IVAR.out.idxstats )
        .mix( MOSDEPTH.out.mosdepth_500 )
        .mix( MOSDEPTH.out.mosdepth_1 )
        .collect()

    MULTIQC( multiqc_ch )
}
