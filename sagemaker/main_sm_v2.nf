#!/usr/bin/env nextflow
// For AWS SageMaker

nextflow.enable.dsl=2

//Output Directory:
params.outdir = "s3://gphl-bioinformatics-output/iter/20250627_rsv_iter_sagemaker/"

//Input Directories and Files:
params.samplesheet = "s3://gphl-bioinformatics-input/rsv/RSV_WGS_Validation/20250613_RSV_LOD_02/samplesheet_20250621_test_bwa_selectref.csv"
params.k2_human = "s3://gphl-bioinformatics-input/kraken2_human/"
params.rsva_bed = "s3://gphl-bioinformatics-input/rsv/maloney_primers/RSVA.maloney.primer.bed"
params.rsvb_bed = "s3://gphl-bioinformatics-input/rsv/maloney_primers/RSVB.primer.bed"
params.rsva = "s3://gphl-bioinformatics-input/rsv/rsv_references/rsva/bwa_index/"
params.rsvb = "s3://gphl-bioinformatics-input/rsv/rsv_references/rsvb/"
params.multi_ref = "s3://gphl-bioinformatics-input/rsv/rsv_references/ref_rsvab.fasta"
params.consensus_mindepth = "10"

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

process REPORT_DIR {
    publishDir "${params.outdir}/reports", mode: 'copy'
    output:
    path(".outdir")
    script:
    """
    mkdir -p reports
    touch reports/.outdir
    """
}

process FASTQC {
    publishDir "${params.outdir}/${sampleId}/fastqc/raw", mode: 'copy'
    input:
    tuple val(sampleId), path(read1), path(read2)
    output:
    path "*"
    script:
    """
    01_fastqc_raw.sh ${read1} ${read2} ${task.cpus}
    """
}

process FASTP {
    publishDir "${params.outdir}/${sampleId}/fastp", mode: 'copy'
    input:
    tuple val(sampleId), path(read1), path(read2)

    output:
    path("${read1.baseName}.trimmed.gz"), emit: fastp_out_r1
    path("${read2.baseName}.trimmed.gz"), emit: fastp_out_r2
    path("${sampleId}_fastp.html")
    path("${sampleId}_fastp.json")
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
    publishDir "${params.outdir}/${sampleId}/fastqc/trim", mode: 'copy'
    input:
    val(sampleId)
    path(read1)
    path(read2)
    
    output:
    path "*"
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
    path("${sampleId}_filtered_1.fastq"), emit: filtered_r1
    path("${sampleId}_filtered_2.fastq"), emit: filtered_r2
    path("${sampleId}_human_1.fastq")
    path("${sampleId}_human_2.fastq")
    path("${sampleId}_k2_human.txt")
    val(sampleId), emit: sampleId
    tuple val(sampleId), path("${sampleId}_filtered_1.fastq"), path("${sampleId}_filtered_2.fastq"), emit: filteredReads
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
    path("${sampleId}.bbmap_align.covstats.selected.tsv")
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
        tuple val(sampleId), path(read1),path(read2), path(selectedRefTxt)
        path(rsva)
        path(rsvb)
        path(rsva_bed)
        path(rsvb_bed)

    output:
        path("${sampleId}_ivartrim_sort.bam"), emit: bamTrimSort
        path("${sampleId}_ivartrim_sort.bam.bai"), emit: baiTrimSort
        path("${sampleId}_sort.flagstat")
        path("${sampleId}_sort.idxstats")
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
    path("mosdepth_500")
    path("mosdepth_1")

    script:
    """
    10a_mosdepth_coverage.sh ${trim_sort_bam} ${sampleId}_mosdepth500 500 ${task.cpus} 5,10,20,30,50,100,500,1000
    mkdir -p mosdepth_500
    mv ${sampleId}_mosdepth500* mosdepth_500

    # adding per-base coverage output
    10a_mosdepth_coverage.sh ${trim_sort_bam} ${sampleId}_mosdepth1 1 ${task.cpus} 5,10,20,30,50,100,500,1000
    mkdir -p mosdepth_1
    mv ${sampleId}_mosdepth1* mosdepth_1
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
    11_ivar_consensus.sh ${trim_sort_bam} ${sampleId}_consensus ${params.consensus_mindepth}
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
    fi

    INDEX=`find -L \${index}/ -name "*.amb" | sed 's/\\.amb\$//'`
    12_ivar_vc.sh \${INDEX} ${trim_sort_bam} ${sampleId}_vc
    """
}

workflow {
    REPORT_DIR()

    k2_human_ch = Channel.fromPath(params.k2_human)
    rsva_bed_ch = Channel.fromPath(params.rsva_bed)
    rsvb_bed_ch = Channel.fromPath(params.rsvb_bed)
    rsva_ch = Channel.fromPath(params.rsva)
    rsvb_ch = Channel.fromPath(params.rsvb)
    multi_ref_ch = Channel.fromPath(params.multi_ref)

    qc_ch = Channel.fromPath(params.samplesheet)
    | splitCsv(header:true)
    | map { row-> tuple(row.sample, file(row.fastq_1), file(row.fastq_2)) }
    
    FASTQC( qc_ch )

    FASTP( qc_ch )
    
    FASTQC_TRIMMED( FASTP.out.sampleId, FASTP.out.fastp_out_r1, FASTP.out.fastp_out_r2 )

    KRAKEN2_HUMAN( FASTP.out.sampleId, k2_human_ch.first(), FASTP.out.fastp_out_r1, FASTP.out.fastp_out_r2 )

    BBMAP_REF( KRAKEN2_HUMAN.out.sampleId, multi_ref_ch.first(), KRAKEN2_HUMAN.out.filtered_r1, KRAKEN2_HUMAN.out.filtered_r2 )
    
    // Join selectedRefTxt with Kraken2 outputs by sampleId

    bwa_input_ch = KRAKEN2_HUMAN.out.filteredReads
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
}
