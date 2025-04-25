#!/bin/bash

# 9 Trim primers with iVar

# input files: SRR22865223_mapped.bam, iter_RSV_A_primers.bed
# output file: SRR22865223_primertrim.bam
# mapped_BAM_file=${1}
# primers_bed=${2}
# prefixname_out=${3}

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

ivar trim -e \
  -i ${1} \
  -b ${2} \
  -p ${3}
  # creates BAM file

