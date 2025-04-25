#!/bin/bash

# 4 Run FastQC - Quality Control of trimmed reads

# each read creates 2 files: .zip and .html
# input files: SRR22865223_1.fastq, SRR22865223_2.fastq
# output files: SRR22865223_1_fastqc.zip, _2_fastqc.zip, _1_fastqc.html, _2_fastqc.html
# read_1=${1}
# read_2=${2}
# num_threads=${3}
# memory=${4}

set -euxo pipefail

if [[ "$#" -ne 3 ]]; then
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

# Check for spaces, tabs, or other prohibited characters in any of the variables
if [[ $1 = *" "* ]] || [[ $1 = *$'\t'* ]] || [[ $2 = *" "* ]] || [[ $2 = *$'\t'* ]]; then
  echo "At least one variable contains a space, a tab, or another prohibited character."
  exit 1
else
  echo "None of the variables contain prohibited characters."
fi

fastqc --threads ${3} ${1} ${2}