#!/bin/bash

# 9 Sort and index primer-trimmed reads:

# input file: SRR22865223_primertrim.bam
# output files: SRR22865223_primertrim_sorted.bam, SRR22865223_primertrim_sorted.bai
# primertrim_BAM_file=${1}
# primertrim_sorted_BAM_file=${2}
# num_threads=${3}
# max required memory per thread (specified in bytes: K,M,G)=${4}
# -m ${4}

set -euxo pipefail

if [[ "$#" -ne 3 ]]; then
    echo "Incorrect number of arguments"
    exit 1
fi

if [[ ! -e "${1}" ]]; then
    echo "Error: File does not exist."
    exit 1
fi

# Check for spaces, tabs, or other prohibited characters in any of the variables
if [[ $1 = *" "* ]] || [[ $1 = *$'\t'* ]]; then
  echo "At least one variable contains a space, a tab, or another prohibited character."
  exit 1
else
  echo "None of the variables contain prohibited characters."
fi

samtools sort -@ ${3} ${1} > ${2}
samtools index -@ ${3} ${2}
