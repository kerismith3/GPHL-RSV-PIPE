#!/bin/bash

# 8 Align, map, sort, trim:

# input files: ref_gisaid_rsva_EPI_ISL_412866.fasta, SRR22865223_filtered_1.fastq, SRR22865223_filtered_2.fastq
# will also need indexed reference file in directory: ref_gisaid_rsva_EPI_ISL_412866.fasta.fai
# output files: SRR22865223_ivartrim_sorted.bam and indexed files
# filtered_reads_1=${1}
# filtered_reads_2=${2}
# reference=${3}
# output_aligned_BAM=${4}
# num_threads=${5}
# output_mapped_BAM=${6}
# output_mapped_sorted_BAM=${7}
# flagstat_file=${8}
# idxstats_file=${9}
# primers_bed=${10}
# prefixname_out=${11}
# output_trimmed_BAM={12}
# output_trimmed_sorted_BAM=${13}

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

# create aligned bam file
bwa mem -Y ${3} -t ${5} ${1} ${2} | samtools view -@ ${5} -b - > ${4}

# remove unmapped reads, sort, and index
samtools view -@ ${5} -F 0x04 -b ${4} > ${6}
samtools sort -@ ${5} ${6} > ${7}
samtools index -@ ${5} ${7}

# QCs:

samtools flagstat -@ ${5} ${7} > ${8}
samtools idxstats ${7} > ${9}

# trim primers
ivar trim -e \
  -i ${7} \
  -b ${10} \
  -p ${11}

# sort and index trimmed bam file
samtools sort -@ ${5} ${12} > ${13}
samtools index -@ ${5} ${12}


