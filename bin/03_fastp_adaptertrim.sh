#!/bin/bash

# 3 Adapter Trimming

# input files: SRR22865223_1.fastq, SRR22865223_2.fastq
# output files: SRR22865223_1_fastp.fastq, SRR22865223_2_fastp.fastq, SRR22865223_1_fastp.json, SRR22865223_1_fastp.html
# num_threads=${1}
# read_1=${2}
# read_2=${3}
# out1=${4}
# out2=${5}
# json=${6}
# html=${7}

set -euxo pipefail

if [[ "$#" -ne 7 ]]; then
    echo "Incorrect number of arguments"
    exit 1
fi

if [[ ! -e "${2}" ]]; then
    echo "Error: File R1 does not exist."
    exit 1
fi

if [[ ! -e "${3}" ]]; then
    echo "Error: File R2 does not exist."
    exit 1
fi

# Check for spaces, tabs, or other prohibited characters in any of the variables
if [[ $2 = *" "* ]] || [[ $2 = *$'\t'* ]] || [[ $3 = *" "* ]] || [[ $3 = *$'\t'* ]]; then
  echo "At least one variable contains a space, a tab, or another prohibited character."
  exit 1
else
  echo "None of the variables contain prohibited characters."
fi

fastp --thread ${1} \
  --in1 ${2} \
  --in2 ${3} \
  --out1 ${4} \
  --out2 ${5} \
  --json ${6} \
  --html ${7} \
  --cut_front \
  --cut_tail \
  --trim_poly_x \
  --cut_mean_quality 20 \
  --qualified_quality_phred 20 \
  --unqualified_percent_limit 20 \
  --length_required 50
