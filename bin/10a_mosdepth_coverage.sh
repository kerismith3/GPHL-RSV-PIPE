#!/bin/bash

# 10 Coverage and depth analysis with Mosdepth

# input files: SRR22865223_primertrim_sorted.bam AND .bai (even though .bai is not in command)
# output files: SRR22865223_mosdepth.bed.gz, .bed.gz.csi, txt files
# primertrim_sorted_BAM_file=${1}
# prefixname_out=${2}
# region/window_size=${3}
# num_threads=${4}
# depth_thresholds=${5}

set -euxo pipefail

if [[ "$#" -ne 5 ]]; then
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

mosdepth --by ${3} \
  --threads ${4} \
  --thresholds ${5} \
  ${2} ${1}
