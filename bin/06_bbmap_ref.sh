#!/bin/bash

# 6 Select reference genome (RSV A or B) by multi-reference alignment with BBMap

# input files: filtered_reads_1.fastq, filtered_reads_2.fastq, multi_ref.fasta
# output files: sampleId.bam, sampleId.bbmap_align.covstats.tsv
# multi_ref=${1}
# filtered_reads_1=${2}
# filtered_reads_2=${3}
# sampleId_prefix=${4}
# num_threads=${5}
# memory=${6}

set -euxo pipefail

if [[ "$#" -ne 6 ]]; then
    echo "Incorrect number of arguments"
    exit 1
fi

if [[ ! -e "${1}" ]]; then
    echo "Error: File Multi_Reference.fasta does not exist."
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
if [[ $1 = *" "* ]] || [[ $1 = *$'\t'* ]] || [[ $2 = *" "* ]] || [[ $2 = *$'\t'* ]] || [[ $3 = *" "* ]] || [[ $3 = *$'\t'* ]]; then
  echo "At least one variable contains a space, a tab, or another prohibited character."
  exit 1
else
  echo "None of the variables contain prohibited characters."
fi

bbmap.sh ref=${1} in=${2} in2=${3} \
  covstats=${4}.bbmap_align.covstats.tsv \
  local=true maxindel=80 \
  threads=${5} -Xmx${6}g &> ${4}.bbmap.log
