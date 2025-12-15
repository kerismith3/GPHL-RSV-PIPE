#!/usr/bin/env nextflow
// For AWS SageMaker

//Output Directory:
params.outdir = "s3://gphl-bioinformatics-output/iter/20250627_rsv_iter_sagemaker/"

//Input Directories and Files:
params.samplesheet = "s3://gphl-bioinformatics-input/rsv/RSV_WGS_Validation/20250613_RSV_LOD_02/samplesheet_20250621_test_bwa_selectref.csv"
params.primer_bed = "s3://gphl-bioinformatics-input/rsv/maloney_primers/RSVA.maloney.primer.bed"

// Error Checking
if (!params.outdir) exit 1, "required parameter 'outdir' missing"
if (!params.samplesheet) exit 1, "required parameter 'samplesheet' missing"
if (!params.primer_bed) exit 1, "required parameter 'primer_bed' missing"

process MOSDEPTH {
    publishDir "${params.outdir}/${sampleId}/cov_depth", mode: 'copy'
    input:
    tuple val(sampleId), path(trim_sort_bam), path(trim_sort_bai), path(primer_bed)
    output:
    tuple val(sampleId), path("mosdepth_amplicon"), emit: mosdepth_amplicon

    script:
    """
    10a_mosdepth_coverage_amplicon.sh ${trim_sort_bam} ${sampleId}_mosdepth_amplicon ${primer_bed} ${task.cpus} 5,10,20,30,50,100,500,1000
    mkdir -p mosdepth_amplicon
    mv ${sampleId}_mosdepth_amplicon* mosdepth_amplicon

    """
}

process PLOT_MOSDEPTH_REGIONS {
    publishDir "${params.outdir}/combined_analysis", mode: 'copy'
    input:
    path mosdepth_amplicon_dirs

    output:
    path '*heatmap.pdf' , optional:true, emit: heatmap_pdf
    path '*heatmap.tsv' , optional:true, emit: heatmap_tsv
    path "versions.yml" , emit: versions

    script:
    // Collect all .regions.bed.gz files from mosdepth output directories
    """
    # Find all regions.bed.gz files
    REGIONS_FILES=\$(find . -name "*.regions.bed.gz" | tr '\\n' ',' | sed 's/,\$//')

    plot_mosdepth_regions.r \\
        --input_files \$REGIONS_FILES \\
        --output_dir ./ \\
        --output_suffix mosdepth_heatmap

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        r-base: \$(echo \$(R --version 2>&1) | sed 's/^.*R version //; s/ .*\$//')
    END_VERSIONS
    """
}


workflow {

    // Load primer bed file
    primer_bed_ch = Channel.fromPath(params.primer_bed)

    // Parse samplesheet with BAM files
    // Expected format: sample,bam
    // BAI files should be in same location as BAM with .bai extension
    bam_ch = Channel.fromPath(params.samplesheet)
        | splitCsv(header:true)
        | map { row ->
            def bam = file(row.bam)
            def bai = file(row.bam + ".bai")
            tuple(row.sample, bam, bai)
        }

    // Combine BAM channel with primer bed
    mosdepth_input = bam_ch.combine(primer_bed_ch)

    // Run mosdepth on each sample
    MOSDEPTH(mosdepth_input)

    // Collect all mosdepth outputs and create heatmap
    PLOT_MOSDEPTH_REGIONS( MOSDEPTH.out.mosdepth_amplicon.collect() )

}