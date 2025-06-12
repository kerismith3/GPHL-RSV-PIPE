#!/bin/bash

# 8 Align:

# input files: ref_gisaid_rsva_EPI_ISL_412866.fasta, SRR22865223_filtered_1.fastq, SRR22865223_filtered_2.fastq
# will also need indexed reference file in directory: ref_gisaid_rsva_EPI_ISL_412866.fasta.fai
# output files: SRR22865223_aligned.sam
# filtered_reads_1=${1}
# filtered_reads_2=${2}
# reference=${3}
# output_SAM_file=${4}
# num_threads=${5}

set -euxo pipefail

if [[ "$#" -ne 5 ]]; then
    echo "Incorrect number of arguments"
    exit 1
fi

if [[ ! -e "${1}" ]]; then
    echo "Error: File R1 does not exist."
    exit 1
fi

if [[ ! -e "${2}" ]]; then
    echo "Error: File R2 does not exist."
    exit 1
fi

if [[ ! -e "${3}" ]]; then
    echo "Error: File Reference does not exist."
    exit 1
fi

# Check for spaces, tabs, or other prohibited characters in any of the variables
if [[ $1 = *" "* ]] || [[ $1 = *$'\t'* ]] || [[ $2 = *" "* ]] || [[ $2 = *$'\t'* ]] || [[ $3 = *" "* ]] || [[ $3 = *$'\t'* ]]; then
  echo "At least one variable contains a space, a tab, or another prohibited character."
  exit 1
else
  echo "None of the variables contain prohibited characters."
fi

bwa mem -Y ${3} -t ${5} ${1} ${2} > ${4}
