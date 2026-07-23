#!/bin/bash

# 12 Variant calling with iVar

# input files: SRR22865223_primertrim_sorted.bam, ref_gisaid_rsva_EPI_ISL_412866.fasta
# output files: SRR22865223_vc.tsv
# reference=${1}
# primertrim_sorted_BAM_file=${2}
# prefix_out=${3}

set -euxo pipefail

if [[ "$#" -ne 3 ]]; then
    echo "Incorrect number of arguments"
    exit 1
fi

if [[ ! -e "${1}" ]]; then
    echo "Error: File does not exist."
    exit 1
fi

if [[ ! -e "${2}" ]]; then
    echo "Error: File does not exist."
    exit 1
fi

# Check for spaces, tabs, or other prohibited characters in any of the variables
if [[ $1 = *" "* ]] || [[ $1 = *$'\t'* ]] || [[ $2 = *" "* ]] || [[ $2 = *$'\t'* ]]; then
  echo "At least one variable contains a space, a tab, or another prohibited character."
  exit 1
else
  echo "None of the variables contain prohibited characters."
fi

samtools mpileup --ignore-overlaps \
  --count-orphans \
  --no-BAQ \
  --max-depth 0 \
  --min-BQ 0 \
  --reference ${1} ${2} | ivar variants -r ${1} -p ${3} -t 0.25 -q 20 -m 10
