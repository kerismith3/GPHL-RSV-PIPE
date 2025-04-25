#!/usr/bin/env nextflow
// For AWS HealthOmics

nextflow.enable.dsl=2

//Output Directory:
params.outdir = "/mnt/workflow/pubdir"

//Input Directories and Files: (keep blank since parameters are input manually when starting a run)
params.samplesheet = ""
params.k2_human = ""
params.rsva_bed = ""
params.rsvb_bed = ""
params.rsva = ""
params.rsvb = ""
params.multi_ref = ""
params.consensus_mindepth = ""

// Error Checking
if (!params.outdir) exit 1, "required parameter 'outdir' missing"
if (!params.samplesheet) exit 1, "required parameter 'samplesheet' missing"
if (!params.k2_human) exit 1, "required parameter 'k2_human' missing"
if (!params.rsva_bed) exit 1, "required parameter 'rsva_bed' missing"
if (!params.rsvb_bed) exit 1, "required parameter 'rsvb_bed' missing"
if (!params.rsva) exit 1, "required parameter 'rsva' missing"
if (!params.rsvb) exit 1, "required parameter 'rsvb' missing"
if (!params.consensus_mindepth) exit 1, "required parameter 'consensus_mindepth' missing"
//if (!params.consensus_mindepth.isInteger() || params.consensus_mindepth.toInteger() <= 0) exit 1, "required parameter 'consensus_mindepth' must be a positive integer"

process FASTQC {
    publishDir "${params.outdir}/${sampleId}/fastqc", mode: 'copy'
    input:
    tuple val(sampleId), file(read1), file(read2)
    output:
    path "*", emit: outputFastqc
    script:
    """
    01_fastqc_raw.sh ${read1} ${read2} ${task.cpus}
    """
}

process FASTP {
    publishDir "${params.outdir}/${sampleId}/fastp", mode: 'copy'
    input:
    tuple val(sampleId), file(read1), file(read2)

    output:
    path "${read1.baseName}.trimmed.gz", emit: fastp_out_r1
    path "${read2.baseName}.trimmed.gz", emit: fastp_out_r2
    path "${sampleId}_fastp.html", emit: fastp_out_html
    path "${sampleId}_fastp.json", emit: fastp_out_json
    val(sampleId), emit: sampleId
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
    val(sampleId)
    path(read1)
    path(read2)
    
    output:
    path "*", emit: outputFastqcTrimmed
    script:
    """
    04_fastqc_trim.sh ${read1} ${read2} ${task.cpus}
    """
}

process KRAKEN2_HUMAN {
    publishDir "${params.outdir}/${sampleId}/kraken2", mode: 'copy'
    input:
    val(sampleId)
    path(k2_human)
    path(read1)
    path(read2)
    
    output:
    path "${sampleId}_filtered_1.fastq", emit: filtered_r1
    path "${sampleId}_filtered_2.fastq", emit: filtered_r2
    path "${sampleId}_human_1.fastq", emit: human_r1
    path "${sampleId}_human_2.fastq", emit: human_r2
    path "${sampleId}_k2_human.txt", emit: report
    val(sampleId), emit: sampleId

    script:
    """
    05_k2_human.sh ${read1} ${read2} ${k2_human} ${sampleId} ${task.cpus}
    """
}

process BBMAP_REF {
    publishDir "${params.outdir}/${sampleId}/bbmap", mode: 'copy'
    input:
    val(sampleId)
    path(multi_ref)
    path(read1)
    path(read2)

    output:
    val(sampleId), emit: sampleId
    //val(selected_ref), emit: selectedRef
    path("${sampleId}.bbmap_align.covstats.selected.tsv"), emit: bbmapSelect
    path("${sampleId}.bbmap.log"), emit: bbmapLog
    path("${sampleId}.selected_ref.txt"), emit: selectedRefTxt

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
    //selected_ref = sh(script: "awk 'NR==2 {print \$1}' ${sampleId}.bbmap_align.covstats.selected.tsv", returnStdout: true).trim()
}

process SPADES {
    publishDir "${params.outdir}/${sampleId}", mode: 'copy'
    input:
    val(sampleId)
    path(read1)
    path(read2)
    
    output:
    path("${sampleId}_spades_outdir"), emit: spadesOutDir
    val(sampleId), emit: sampleId

    script:
    """
    #7_spades_denovo.sh ${read1} ${read2} ${task.cpus} ${sampleId}_spades_outdir "${task.memory}"
    mkdir -p ${sampleId}_spades_outdir
    touch ${sampleId}_spades_outdir/SAMPLE_OUTPUT
    """
}

process BWA_SAMTOOLS_IVAR {
    publishDir "${params.outdir}/${sampleId}/bam", mode: 'copy'
    input:
    val(sampleId)
    path(read1)
    path(read2)
    path(selectedRefTxt)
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

    script:

    // def index = ""
    // def primers_bed = ""
    // if ("${selected_ref}" == "EPI_ISL_412866") {
    //     index = "${params.rsva}"
    //     primers_bed = "${params.rsva_bed}"
    // } else if ("${selected_ref}" == "EPI_ISL_1653999") {
    //     index = "${params.rsvb}"
    //     primers_bed = "${params.rsvb_bed}"
    // }

    """
    selected_ref=`cat ${selectedRefTxt}`

    if [ "\${selected_ref}" == "EPI_ISL_412866" ]; then
        index="${rsva}"
        primers_bed="${rsva_bed}"
    elif [ "\${selected_ref}" == "EPI_ISL_1653999" ]; then
        index="${rsvb}"
        primers_bed="${rsvb_bed}"
    fi
    
    INDEX=`find -L \${index}/ -name "*.amb" | sed 's/\\.amb\$//'`
    08a_bwa_samtools_ivar.sh ${read1} ${read2} \${INDEX} ${sampleId}_aligned.bam ${task.cpus} \
    ${sampleId}_map.bam ${sampleId}_sort.bam ${sampleId}_sort.flagstat ${sampleId}_sort.idxstats \
    \${primers_bed} ${sampleId}_ivartrim ${sampleId}_ivartrim.bam ${sampleId}_ivartrim_sort.bam
    """
}

process MOSDEPTH {
    publishDir "${params.outdir}/${sampleId}/cov_depth", mode: 'copy'
    input:
    val(sampleId)
    path(trim_sort_bam)
    path(trim_sort_bai)
    output:
    val(sampleId), emit: sampleId
    path("mosdepth_outdir"), emit: mosdepth_outdir

    script:
    """
    10a_mosdepth_coverage.sh ${trim_sort_bam} ${sampleId}_mosdepth 500 ${task.cpus} 1,10,20,50,100,500,1000
    mkdir -p mosdepth_outdir
    mv ${sampleId}_mosdepth* mosdepth_outdir
    """
}

process SAM_COV {
    publishDir "${params.outdir}/${sampleId}/cov_depth", mode: 'copy'
    input:
    val(sampleId)
    path(trim_sort_bam)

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
    val(sampleId)
    path(trim_sort_bam)

    output:
    val(sampleId), emit: sampleId
    path("${sampleId}_consensus.qual.txt")
    path("${sampleId}_consensus.fa")

    script:
    """
    11_ivar_consensus.sh ${trim_sort_bam} ${sampleId}_consensus ${params.consensus_mindepth}
    """
}

process VC {
    publishDir "${params.outdir}/${sampleId}", mode: 'copy'
    input:
    val(sampleId)
    path(trim_sort_bam)
    path(selectedRefTxt)
    path(rsva)
    path(rsvb)

    output:
    val(sampleId), emit: sampleId
    path("${sampleId}_vc.tsv"), emit: ivarVC

    script:
    // def index = ""
    // if ("${selected_ref}" == "EPI_ISL_412866") {
    //     index = "${params.rsva}"
    // } else if ("${selected_ref}" == "EPI_ISL_1653999") {
    //     index = "${params.rsvb}"
    // }

    """
    selected_ref=`cat ${selectedRefTxt}`

    if [ "\${selected_ref}" == "EPI_ISL_412866" ]; then
        index="${rsva}"
    elif [ "\${selected_ref}" == "EPI_ISL_1653999" ]; then
        index="${rsvb}"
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

    qc_ch = Channel.fromPath(params.samplesheet) \
    | splitCsv(header:true) \
    | map { row-> tuple(row.sample, file(row.fastq_1), file(row.fastq_2)) } \
    | FASTQC

    k2_class_ch = Channel.fromPath(params.samplesheet) \
    | splitCsv(header:true) \
    | map { row-> tuple(row.sample, file(row.fastq_1), file(row.fastq_2)) }

    FASTP( k2_class_ch )
    
    FASTQC_TRIMMED( FASTP.out.sampleId, FASTP.out.fastp_out_r1, FASTP.out.fastp_out_r2 )

    KRAKEN2_HUMAN( FASTP.out.sampleId, k2_human_ch.first(), FASTP.out.fastp_out_r1, FASTP.out.fastp_out_r2 )

    BBMAP_REF( KRAKEN2_HUMAN.out.sampleId, multi_ref_ch.first(), KRAKEN2_HUMAN.out.filtered_r1, KRAKEN2_HUMAN.out.filtered_r2 )
    
    SPADES( KRAKEN2_HUMAN.out.sampleId, KRAKEN2_HUMAN.out.filtered_r1, KRAKEN2_HUMAN.out.filtered_r2 )

    BWA_SAMTOOLS_IVAR( KRAKEN2_HUMAN.out.sampleId, KRAKEN2_HUMAN.out.filtered_r1, KRAKEN2_HUMAN.out.filtered_r2, BBMAP_REF.out.selectedRefTxt, rsva_ch.first(), rsvb_ch.first(), rsva_bed_ch.first(), rsvb_bed_ch.first() )

    MOSDEPTH( BWA_SAMTOOLS_IVAR.out.sampleId, BWA_SAMTOOLS_IVAR.out.bamTrimSort, BWA_SAMTOOLS_IVAR.out.baiTrimSort )

    SAM_COV( BWA_SAMTOOLS_IVAR.out.sampleId, BWA_SAMTOOLS_IVAR.out.bamTrimSort )

    CONSENSUS( BWA_SAMTOOLS_IVAR.out.sampleId, BWA_SAMTOOLS_IVAR.out.bamTrimSort )

    VC( BWA_SAMTOOLS_IVAR.out.sampleId, BWA_SAMTOOLS_IVAR.out.bamTrimSort, BBMAP_REF.out.selectedRefTxt, rsva_ch.first(), rsvb_ch.first() )
}
