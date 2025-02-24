<<<<<<< HEAD
#!/usr/bin/env nextflow
//For AWS HealthOmics

// test 
nextflow.enable.dsl=2

//Output Directory:
params.outdir = "/mnt/workflow/pubdir"

//Input Directories and Files:
params.samplesheet = ""
params.k2_pluspf = ""
params.k2_human = ""
params.bed = ""
params.ref = ""
params.consensus_mindepth = ""

if (!params.outdir) exit 1, "required parameter 'outdir' missing"
if (!params.samplesheet) exit 1, "required parameter 'samplesheet' missing"
if (!params.k2_pluspf) exit 1, "required parameter 'k2_pluspf' missing"
if (!params.k2_human) exit 1, "required parameter 'k2_human' missing"
if (!params.bed) exit 1, "required parameter 'bed' missing"
if (!params.ref) exit 1, "required parameter 'ref' missing"
if (!params.consensus_mindepth) exit 1, "required parameter 'consensus_mindepth' missing"
//if (!params.consensus_mindepth.isInteger() || params.consensus_mindepth.toInteger() <= 0) exit 1, "required parameter 'consensus_mindepth' must be a positive integer"

process FASTQC {
    publishDir "${params.outdir}/${sampleId}"
    input:
    tuple val(sampleId), file(read1), file(read2)
    output:
    path "*", emit: outputFastqc
    script:
    """
    1_fastqc_raw.sh ${read1} ${read2} ${task.cpus}
    """
}

process KRAKEN2_CLASS {
    publishDir "${params.outdir}/${sampleId}"
    input:
    tuple val(sampleId), file(read1), file(read2)
    path(k2_pluspf)

    output:
    path "${sampleId}_k2_class_report.txt", emit: k2ClassOut

    script:
    """
    2_k2_class.sh ${read1} ${read2} ${k2_pluspf} ${sampleId}_k2_class_report.txt ${task.cpus}
    kraken2 --version > ${sampleId}_k2_class_report.txt
    """
}

process FASTP {
    publishDir "${params.outdir}/${sampleId}"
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
    3_fastp_adaptertrim.sh ${task.cpus} \\
        ${read1} \\
        ${read2} \\
        ${read1.baseName}.trimmed.gz \\
        ${read2.baseName}.trimmed.gz \\
        ${sampleId}_fastp.json \\
        ${sampleId}_fastp.html
    """
}

process FASTQC_TRIMMED {
    publishDir "${params.outdir}/${sampleId}"
    input:
    val(sampleId)
    path(read1)
    path(read2)
    
    output:
    path "*", emit: outputFastqcTrimmed
    script:
    """
    4_fastqc_trim.sh ${read1} ${read2} ${task.cpus}
    """
}

process KRAKEN2_HUMAN {
    publishDir "${params.outdir}/${sampleId}"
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
    5_k2_human.sh ${read1} ${read2} ${k2_human} ${sampleId} ${task.cpus}
    """
}

process SPADES {
    publishDir "${params.outdir}/${sampleId}"
    input:
    val(sampleId)
    path(read1)
    path(read2)
    
    output:
    path("${sampleId}_spades_outdir"), emit: spadesOutDir
    val(sampleId), emit: sampleId

    script:
    """
    mkdir -p ${sampleId}_spades_outdir
    7_spades_denovo.sh ${read1} ${read2} ${task.cpus} ${sampleId}_spades_outdir "${task.memory}"
    """
}

process BWA_MEM {
    publishDir "${params.outdir}/${sampleId}"
    input:
    val(sampleId)
    path(read1)
    path(read2)
    path(ref_fasta)

    output:
    path("${sampleId}_aligned.sam"), emit: bwamemOutSam
    val(sampleId), emit: sampleId

    script:
    """
    INDEX=`find -L ./ -name "*.amb" | sed 's/\\.amb\$//'`
    8a_bwa_align.sh ${read1} ${read2} \${INDEX} ${sampleId}_aligned.sam ${task.cpus}
    """
}

process SAM_SORT_INDEX {
    publishDir "${params.outdir}/${sampleId}"
    input:
    val(sampleId)
    path(aligned_sam)

    output:
    path("${sampleId}_sorted.bam"), emit: bamSortIndex
    path("${sampleId}_sorted.flagstat"), emit: flagstat
    path("${sampleId}_sorted.idxstats"), emit: idxstats
    path("${sampleId}_mapped.bam"), emit: bamMap
    val(sampleId), emit: sampleId

    script:
    """
    8b_samtools_sort_index.sh ${aligned_sam} \\
        ${sampleId}_sorted.bam \\
        ${sampleId}_sorted.flagstat \\
        ${sampleId}_sorted.idxstats \\
        ${sampleId}_mapped.bam \\
        ${task.cpus}
    """
}

process IVAR_TRIM {
    publishDir "${params.outdir}/${sampleId}"
    input:
    val(sampleId)
    path(mapped_bam)
    path(primers_bed)

    output:
    path("${sampleId}_trimmed.bam"), emit: bamTrim
    val(sampleId), emit: sampleId

    script:
    """
    9a_ivar_primertrim.sh ${mapped_bam} ${primers_bed} ${sampleId}_trimmed.bam
    """
}

process SAM_TRIM_SORT_INDEX {
    publishDir "${params.outdir}/${sampleId}"
    input:
    val(sampleId)
    path(trimmed_bam)

    output:
    path("${sampleId}_trimmed_sorted.bam"), emit: bamTrimSort
    path("${sampleId}_trimmed_sorted.bam.bai"), emit: baiTrimSort
    val(sampleId), emit: sampleId

    script:
    """
    9b_samtools_sort_index_trim.sh ${trimmed_bam} ${sampleId}_trimmed_sorted.bam ${task.cpus}
    """
}

process MOSDEPTH {
    publishDir "${params.outdir}/${sampleId}"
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
    publishDir "${params.outdir}/${sampleId}"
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
    publishDir "${params.outdir}/${sampleId}"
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
    publishDir "${params.outdir}/${sampleId}"
    input:
    val(sampleId)
    path(trim_sort_bam)
    path(ref_fasta)

    output:
    val(sampleId), emit: sampleId
    path("${sampleId}_vc.tsv"), emit: ivarVC

    script:
    """
    INDEX=`find -L ./ -name "*.amb" | sed 's/\\.amb\$//'`
    12_ivar_vc.sh \${INDEX} ${trim_sort_bam} ${sampleId}_vc
    """
}

workflow {
    k2_pluspf_ch = Channel.fromPath(params.k2_pluspf)
    k2_human_ch = Channel.fromPath(params.k2_human)
    bed_ch = Channel.fromPath(params.bed)
    ref_ch = Channel.fromPath(params.ref)

    qc_ch = Channel.fromPath(params.samplesheet) \
    | splitCsv(header:true) \
    | map { row-> tuple(row.sample, file(row.fastq_1), file(row.fastq_2)) } \
    | FASTQC

    k2_class_ch = Channel.fromPath(params.samplesheet) \
    | splitCsv(header:true) \
    | map { row-> tuple(row.sample, file(row.fastq_1), file(row.fastq_2)) }

    KRAKEN2_CLASS( k2_class_ch, k2_pluspf_ch.first() )

    FASTP( k2_class_ch )
    
    FASTQC_TRIMMED( FASTP.out.sampleId, FASTP.out.fastp_out_r1, FASTP.out.fastp_out_r2 )

    KRAKEN2_HUMAN( FASTP.out.sampleId, k2_human_ch.first(), FASTP.out.fastp_out_r1, FASTP.out.fastp_out_r2 )

    SPADES( KRAKEN2_HUMAN.out.sampleId, KRAKEN2_HUMAN.out.filtered_r1, KRAKEN2_HUMAN.out.filtered_r2 )

    BWA_MEM( KRAKEN2_HUMAN.out.sampleId, KRAKEN2_HUMAN.out.filtered_r1, KRAKEN2_HUMAN.out.filtered_r2, ref_ch.first() )

    SAM_SORT_INDEX( BWA_MEM.out.sampleId, BWA_MEM.out.bwamemOutSam )

    IVAR_TRIM( SAM_SORT_INDEX.out.sampleId, SAM_SORT_INDEX.out.bamMap, bed_ch.first() )

    SAM_TRIM_SORT_INDEX( IVAR_TRIM.out.sampleId, IVAR_TRIM.out.bamTrim )

    MOSDEPTH( SAM_TRIM_SORT_INDEX.out.sampleId, SAM_TRIM_SORT_INDEX.out.bamTrimSort, SAM_TRIM_SORT_INDEX.out.baiTrimSort )

    SAM_COV( SAM_TRIM_SORT_INDEX.out.sampleId, SAM_TRIM_SORT_INDEX.out.bamTrimSort )

    CONSENSUS( SAM_TRIM_SORT_INDEX.out.sampleId, SAM_TRIM_SORT_INDEX.out.bamTrimSort )

    VC( SAM_TRIM_SORT_INDEX.out.sampleId, SAM_TRIM_SORT_INDEX.out.bamTrimSort, ref_ch.first() )
}
=======
#!/usr/bin/env nextflow
//For AWS HealthOmics

nextflow.enable.dsl=2

//Output Directory:
params.outdir = "/mnt/workflow/pubdir"

//Input Directories and Files: (keep blank since parameters are input manually when starting a run)
params.samplesheet = ""
params.k2_human = ""
params.bed = ""
params.ref = ""
params.consensus_mindepth = ""

if (!params.outdir) exit 1, "required parameter 'outdir' missing"
if (!params.samplesheet) exit 1, "required parameter 'samplesheet' missing"
if (!params.k2_human) exit 1, "required parameter 'k2_human' missing"
if (!params.bed) exit 1, "required parameter 'bed' missing"
if (!params.ref) exit 1, "required parameter 'ref' missing"
if (!params.consensus_mindepth) exit 1, "required parameter 'consensus_mindepth' missing"
//if (!params.consensus_mindepth.isInteger() || params.consensus_mindepth.toInteger() <= 0) exit 1, "required parameter 'consensus_mindepth' must be a positive integer"

process FASTQC {
    publishDir "${params.outdir}/${sampleId}"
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
    publishDir "${params.outdir}/${sampleId}"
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
    publishDir "${params.outdir}/${sampleId}"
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
    publishDir "${params.outdir}/${sampleId}"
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

process SPADES {
    publishDir "${params.outdir}/${sampleId}"
    input:
    val(sampleId)
    path(read1)
    path(read2)
    
    output:
    path("${sampleId}_spades_outdir"), emit: spadesOutDir
    val(sampleId), emit: sampleId

    script:
    """
    mkdir -p ${sampleId}_spades_outdir
    touch ${sampleId}_spades_outdir/SAMPLE_OUTPUT
    # 07_spades_denovo.sh ${read1} ${read2} ${task.cpus} ${sampleId}_spades_outdir "${task.memory}"
    """
}

process BWA_SAMTOOLS_IVAR {
    publishDir "${params.outdir}/${sampleId}"
    input:
    val(sampleId)
    path(read1)
    path(read2)
    path(ref_fasta)
    path(primers_bed)

    output:
    path("${sampleId}_ivartrim_sort.bam"), emit: bamTrimSort
    path("${sampleId}_ivartrim_sort.bam.bai"), emit: baiTrimSort
    path("${sampleId}_sort.flagstat"), emit: flagstat
    path("${sampleId}_sort.idxstats"), emit: idxstats
    val(sampleId), emit: sampleId

    script:
    """
    INDEX=`find -L ./ -name "*.amb" | sed 's/\\.amb\$//'`
    08a_bwa_samtools_ivar.sh ${read1} ${read2} \${INDEX} ${sampleId}_aligned.bam ${task.cpus} \
    ${sampleId}_map.bam ${sampleId}_sort.bam ${sampleId}_sort.flagstat ${sampleId}_sort.idxstats \
    ${primers_bed} ${sampleId}_ivartrim ${sampleId}_ivartrim.bam ${sampleId}_ivartrim_sort.bam
    """
}

process MOSDEPTH {
    publishDir "${params.outdir}/${sampleId}"
    input:
    val(sampleId)
    path(trim_sort_bam)
    path(trim_sort_bai)
    output:
    val(sampleId), emit: sampleId
    path("mosdepth_outdir"), emit: mosdepth_outdir

    script:
    """
    10a_mosdepth_coverage.sh ${trim_sort_bam} ${sampleId} 500 ${task.cpus} 1,10,20,50,100,500,1000
    mkdir -p mosdepth_outdir
    mv ${sampleId}* mosdepth_outdir
    """
}

process SAM_COV {
    publishDir "${params.outdir}/${sampleId}"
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
    publishDir "${params.outdir}/${sampleId}"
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
    publishDir "${params.outdir}/${sampleId}"
    input:
    val(sampleId)
    path(trim_sort_bam)
    path(ref_fasta)

    output:
    val(sampleId), emit: sampleId
    path("${sampleId}_vc.tsv"), emit: ivarVC

    script:
    """
    INDEX=`find -L ./ -name "*.amb" | sed 's/\\.amb\$//'`
    12_ivar_vc.sh \${INDEX} ${trim_sort_bam} ${sampleId}_vc
    """
}

workflow {
    k2_human_ch = Channel.fromPath(params.k2_human)
    bed_ch = Channel.fromPath(params.bed)
    ref_ch = Channel.fromPath(params.ref)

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

    SPADES( KRAKEN2_HUMAN.out.sampleId, KRAKEN2_HUMAN.out.filtered_r1, KRAKEN2_HUMAN.out.filtered_r2 )

    BWA_SAMTOOLS_IVAR( KRAKEN2_HUMAN.out.sampleId, KRAKEN2_HUMAN.out.filtered_r1, KRAKEN2_HUMAN.out.filtered_r2, ref_ch.first(), bed_ch.first() )

    MOSDEPTH( BWA_SAMTOOLS_IVAR.out.sampleId, BWA_SAMTOOLS_IVAR.out.bamTrimSort, BWA_SAMTOOLS_IVAR.out.baiTrimSort )

    SAM_COV( BWA_SAMTOOLS_IVAR.out.sampleId, BWA_SAMTOOLS_IVAR.out.bamTrimSort )

    CONSENSUS( BWA_SAMTOOLS_IVAR.out.sampleId, BWA_SAMTOOLS_IVAR.out.bamTrimSort )

    VC( BWA_SAMTOOLS_IVAR.out.sampleId, BWA_SAMTOOLS_IVAR.out.bamTrimSort, ref_ch.first() )
 }
>>>>>>> 1c80ec4019d8ed906b36c4b4fce0c8c7a0990ab2
