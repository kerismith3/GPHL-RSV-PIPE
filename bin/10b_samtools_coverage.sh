#!/bin/bash

# 10 Coverage and depth analysis with Samtools

# input files: SRR22865223_primertrim_sorted.bam
# output files: SRR22865223_samtools_depth.txt
# primertrim_sorted_BAM_file=${1}
# outfile=${2}

set -euxo pipefail

if [[ "$#" -ne 2 ]]; then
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

samtools depth -a ${1} > ${2}