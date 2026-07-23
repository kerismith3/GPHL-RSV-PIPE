#!/usr/bin/env nextflow
nextflow.enable.dsl = 2

def hasExtension(it, extension) {
    it.toString().toLowerCase().endsWith(extension.toLowerCase())
}

workflow INPUT_CHECK {
    main:
    if (!hasExtension(params.samplesheet, "csv")) {
        exit 1, "ERROR: Invalid samplesheet file type. Only CSV files are supported: ${params.samplesheet}"
    }

    ch_input_rows = Channel
        .fromPath(params.samplesheet)
        .splitCsv(header: true)
        .map { row ->
            if (row.size() != 3) {
                exit 1, "ERROR: Input samplesheet contains a row with ${row.size()} column(s). Expects 3 (sample, fastq_1, fastq_2)."
            }

            def id = row.sample
            def fastq_1 = row.fastq_1 ? file(row.fastq_1, checkIfExists: true) : false
            def fastq_2 = row.fastq_2 ? file(row.fastq_2, checkIfExists: true) : false

            if (!id) {
                exit 1, "ERROR: Samplesheet row is missing a 'sample' value."
            }
            if (!fastq_1) {
                exit 1, "ERROR: Sample '${id}' is missing fastq_1. Only paired-end reads are supported."
            }
            if (!fastq_2) {
                exit 1, "ERROR: Sample '${id}' is missing fastq_2. Only paired-end reads are supported."
            }

            // Validate file extensions
            if (!hasExtension(fastq_1, ".fastq.gz")) {
                exit 1, "ERROR: Sample '${id}' fastq_1 file '${fastq_1.getName()}' does not end with .fastq.gz extension."
            }
            if (!hasExtension(fastq_2, ".fastq.gz")) {
                exit 1, "ERROR: Sample '${id}' fastq_2 file '${fastq_2.getName()}' does not end with .fastq.gz extension."
            }

            // Validate R1/R2 patterns are in the correct column
            if (!fastq_1.getName().contains("_R1_")) {
                exit 1, "ERROR: Sample '${id}' fastq_1 file '${fastq_1.getName()}' does not contain '_R1_' in the filename."
            }
            if (!fastq_2.getName().contains("_R2_")) {
                exit 1, "ERROR: Sample '${id}' fastq_2 file '${fastq_2.getName()}' does not contain '_R2_' in the filename."
            }

            tuple(id, fastq_1, fastq_2)
        }

    // Ensure sample IDs and filenames are unique across the whole samplesheet
    ch_input_rows
        .toList()
        .map { rows ->
            def ids           = rows.collect { it[0] }
            def fastq_1_names = rows.collect { it[1].getName() }
            def fastq_2_names = rows.collect { it[2].getName() }

            if (ids.size() != ids.unique().size()) {
                exit 1, "ERROR: Input samplesheet contains duplicated sample IDs!"
            }
            if (fastq_1_names.size() != fastq_1_names.unique().size()) {
                exit 1, "ERROR: Input samplesheet contains duplicated fastq_1 filenames!"
            }
            if (fastq_2_names.size() != fastq_2_names.unique().size()) {
                exit 1, "ERROR: Input samplesheet contains duplicated fastq_2 filenames!"
            }

            log.info "INPUT_CHECK complete: ${rows.size()} sample(s) validated."
        }

    emit:
    reads = ch_input_rows
}
