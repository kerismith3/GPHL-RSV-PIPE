#!/usr/bin/env nextflow
// For AWS SageMaker

//Output Directory:
params.outdir = "s3://gphl-bioinformatics-output/rsv/validation/maloney_vs_primal/rsvb_heatmap/"

//Input Directories and Files:
params.samplesheet = "/home/ec2-user/SageMaker/ks-scripts/primal_bam_rsvb.csv"
params.primer_bed = "/home/ec2-user/SageMaker/ks-scripts/primalscheme_rsvb.bed"

// Error Checking
if (!params.outdir) exit 1, "required parameter 'outdir' missing"
if (!params.samplesheet) exit 1, "required parameter 'samplesheet' missing"
if (!params.primer_bed) exit 1, "required parameter 'primer_bed' missing"

process MOSDEPTH {
    publishDir "${params.outdir}/${sampleId}/cov_depth", mode: 'copy'
    input:
    tuple val(sampleId), path(trim_sort_bam), path(trim_sort_bai), path(primer_bed)
    output:
    path("${sampleId}_mosdepth_amplicon"), emit: mosdepth_amplicon
    path("${sampleId}_mosdepth_amplicon/*.regions.bed.gz"), emit: regions_bed

    script:
    """
    10a_mosdepth_coverage_amplicon.sh ${trim_sort_bam} ${sampleId}_mosdepth_amplicon ${primer_bed} ${task.cpus} 5,10,20,30,50,100,500,1000
    mkdir -p ${sampleId}_mosdepth_amplicon
    mv ${sampleId}_mosdepth_amplicon.* ${sampleId}_mosdepth_amplicon/

    """
}

process PLOT_MOSDEPTH_REGIONS {
    publishDir "${params.outdir}/heatmap", mode: 'copy'
    input:
    path mosdepth_amplicon_region_beds

    output:
    path '*heatmap.pdf' , optional:true, emit: heatmap_pdf
    path '*heatmap.tsv' , optional:true, emit: heatmap_tsv
    path "versions.yml" , emit: versions

    script:
    // Collect all .regions.bed.gz files from mosdepth output directories
    """

    plot_mosdepth_regions_heatmap.r \\
        --input_files ${mosdepth_amplicon_region_beds.join(',')} \\
        --input_suffix .regions.bed.gz \\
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
    PLOT_MOSDEPTH_REGIONS( MOSDEPTH.out.regions_bed.collect() )

}