#!/bin/bash

# 7 De novo assembly:
# Unicycler uses SPAdes to assemble the Illumina reads into an assembly graph

# input files: SRR22865223_filtered_1.fastq, SRR22865223_filtered_2.fastq
# output directory: /spades_assembly
# filtered_reads_1=${1}
# filtered_reads_2=${2}
# num_threads=${3}
# out_dir=${4}
# memory=${5}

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

# Check for spaces, tabs, or other prohibited characters in any of the variables
if [[ $1 = *" "* ]] || [[ $1 = *$'\t'* ]] || [[ $2 = *" "* ]] || [[ $2 = *$'\t'* ]]; then
  echo "At least one variable contains a space, a tab, or another prohibited character."
  exit 1
else
  echo "None of the variables contain prohibited characters."
fi

spades.py -t ${3} \
    -m ${5//[!0-9]/} \
    -1 ${1} \
    -2 ${2} \
    -o ${4}
