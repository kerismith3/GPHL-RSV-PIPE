#!/bin/bash
# Usage: script.sh <read1> <read2> <reference_prefix> <primers_bed> <sampleId> <threads>

set -euxo pipefail

if [[ "$#" -ne 6 ]]; then
    echo "Usage: $0 <read1> <read2> <ref_prefix> <primers_bed> <sampleId> <threads>"
    exit 1
fi

read1="$1"
read2="$2"
reference="$3"
primers_bed="$4"
sample="$5"
threads="$6"

# Derived output filenames
aligned_bam="${sample}_aligned.bam"
mapped_bam="${sample}_map.bam"
sorted_bam="${sample}_sort.bam"
flagstat="${sample}_sort.flagstat"
idxstats="${sample}_sort.idxstats"
ivar_prefix="${sample}_ivartrim"
trimmed_bam="${ivar_prefix}.bam"
trimmed_sorted_bam="${ivar_prefix}_sort.bam"

# Alignment
bwa mem -Y "$reference" -t "$threads" "$read1" "$read2" \
    | samtools view -@ "$threads" -b - > "$aligned_bam"

# Filter, sort, index
samtools view -@ "$threads" -F 0x04 -b "$aligned_bam" > "$mapped_bam"
samtools sort -@ "$threads" "$mapped_bam" -o "$sorted_bam"
samtools index -@ "$threads" "$sorted_bam"

# QC
samtools flagstat -@ "$threads" "$sorted_bam" > "$flagstat"
samtools idxstats "$sorted_bam" > "$idxstats"

# Trim primers
ivar trim -e -i "$sorted_bam" -b "$primers_bed" -p "$ivar_prefix"

# Final sort/index
samtools sort -@ "$threads" "$trimmed_bam" -o "$trimmed_sorted_bam"
samtools index -@ "$threads" "$trimmed_sorted_bam"
=======
#!/bin/bash

# Align, map, sort, trim:
# Usage: script.sh <filtered_reads_1> <filtered_reads_2> <reference> <output_aligned_BAM> <num_threads> 
#                <output_mapped_BAM> <output_mapped_sorted_BAM> <flagstat_file> <idxstats_file>
#                <primers_bed> <prefixname_out> <output_trimmed_BAM> <output_trimmed_sorted_BAM>

set -euxo pipefail

# Assigning variables from arguments
filtered_reads_1="${1}"
filtered_reads_2="${2}"
reference_fasta="${3}"
output_aligned_BAM="${4}"
num_threads="${5}"
output_mapped_BAM="${6}"
output_mapped_sorted_BAM="${7}"
flagstat_file="${8}"
idxstats_file="${9}"
primers_bed="${10}"
prefixname_out="${11}"
output_trimmed_BAM="${12}"
output_trimmed_sorted_BAM="${13}"

if [[ "$#" -ne 13 ]]; then
    echo "Incorrect number of arguments"
    exit 1
fi

for file in "${filtered_reads_1}" "${filtered_reads_2}" "${reference_fasta}"; do
    if [[ ! -e "$file" ]]; then
        echo "Error: File $file does not exist."
        exit 1
    fi
done

# Check for prohibited characters
for arg in "$@"; do
    if [[ "$arg" = *" "* ]] || [[ "$arg" = *$'\t'* ]]; then
        echo "Error: Argument '$arg' contains spaces or tabs."
        exit 1
    fi
done

# Create aligned BAM file
bwa mem -Y "${reference_fasta}" -t "${num_threads}" "${filtered_reads_1}" "${filtered_reads_2}" | samtools view -@ "${num_threads}" -b - > "${output_aligned_BAM}"

# Remove unmapped reads, sort, and index
samtools view -@ "${num_threads}" -F 0x04 -b "${output_aligned_BAM}" > "${output_mapped_BAM}"
samtools sort -@ "${num_threads}" "${output_mapped_BAM}" -o "${output_mapped_sorted_BAM}"
samtools index -@ "${num_threads}" "${output_mapped_sorted_BAM}"

# Quality Control
samtools flagstat -@ "${num_threads}" "${output_mapped_sorted_BAM}" > "${flagstat_file}"
samtools idxstats "${output_mapped_sorted_BAM}" > "${idxstats_file}"

# Trim primers
ivar trim -e -i "${output_mapped_sorted_BAM}" -b "${primers_bed}" -p "${prefixname_out}"

# Sort and index trimmed BAM file
samtools sort -@ "${num_threads}" "${output_trimmed_BAM}" -o "${output_trimmed_sorted_BAM}"
samtools index -@ "${num_threads}" "${output_trimmed_sorted_BAM}"
