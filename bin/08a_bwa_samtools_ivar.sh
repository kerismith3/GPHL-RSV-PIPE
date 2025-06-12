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
