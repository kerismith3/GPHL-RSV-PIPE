#!/bin/bash

# 5 Human reads scrubbing: Remove host/human reads using Kraken2 with HumanDB database

# input files: SRR22865223_1_fastp.fastq, SRR22865223_2_fastp.fastq, humandb
# output files: SRR22865223_filtered#.fastq, SRR22865223_human#.fastq, SRR22865223_k2_human.txt
# trimmed_read_1=${1}
# trimmed_read_2=${2}
# humandb=${3}
# filtered_reads=${4}
# human_reads=${5}
# report=${6}
# num_threads=${7}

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
  --unclassified-out ${4}_filtered#.fastq \
  --classified-out ${4}_human#.fastq \
  --report ${4}_k2_human.txt \
  --paired ${1} ${2}
