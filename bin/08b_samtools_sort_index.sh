#!/bin/bash

# 8  Convert to BAM, sort and index:

# input files: SRR22865223_aligned.sam
# output files: SRR22865223_aligned_sorted.bam, SRR22865223_aligned_sorted.flagstat, SRR22865223_aligned_sorted.idxstats, SRR22865223_mapped.bam
# SAM_file=${1}
# sorted_BAM_file=${2}
# flagstat_file=${3}
# idxstats_file=${4}
# mapped_BAM_file=${5}
# num_threads=${6}
# max required memory per thread (specified in bytes: K,M,G)=${7}
# -m ${7}

set -euxo pipefail

if [[ "$#" -ne 6 ]]; then
    echo "Incorrect number of arguments"
    exit 1
fi

if [[ ! -e "${1}" ]]; then
    echo "Error: File R1 does not exist."
    exit 1
fi

# Check for spaces, tabs, or other prohibited characters in any of the variables
if [[ $1 = *" "* ]] || [[ $1 = *$'\t'* ]]; then
  echo "At least one variable contains a space, a tab, or another prohibited character."
  exit 1
else
  echo "None of the variables contain prohibited characters."
fi

samtools sort -@ ${6} ${1} > ${2} # creates BAM file
samtools index -@ ${6} ${2} # creates BAI file

# QCs:

samtools flagstat -@ ${6} ${2} > ${3}
samtools idxstats ${2} > ${4}

# Discard unmapped reads

samtools view -@ ${6} -F 0x04 -b ${2} > ${5}
samtools index -@ ${6} ${5}
