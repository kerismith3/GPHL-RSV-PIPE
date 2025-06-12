#!/bin/bash

# 2 Run Kraken2 - Taxonomic classification of raw reads
# Using PlusPF database

# Illumina Sample Naming Format
# ${r1//_L001_R1_001.fastq.gz/}.txt

# input files: SRR22865223_1.fastq, SRR22865223_2.fastq, k2_pluspf_20230605
# output files: SRR22865223_k2_class_report.txt
# read_1=${1}
# read_2=${2}
# database=${3}
# report=${4}
# num_threads=${5}


set -euxo pipefail

# report=${1%%.fastq*}.txt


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

if [[ ! -d "${3}" ]]; then
    echo "${3} does not exist ... exiting"
    exit 1
fi

# Check for spaces, tabs, or other prohibited characters in any of the variables
if [[ $1 = *" "* ]] || [[ $1 = *$'\t'* ]] || [[ $2 = *" "* ]] || [[ $2 = *$'\t'* ]] || [[ $3 = *" "* ]] || [[ $3 = *$'\t'* ]]; then
  echo "At least one variable contains a space, a tab, or another prohibited character."
  exit 1
else
  echo "None of the variables contain prohibited characters."
fi

kraken2 --threads ${5} \
  --db ${3} \
  --report ${4} \
  --paired ${1} ${2}
