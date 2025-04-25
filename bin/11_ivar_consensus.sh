#!/bin/bash

# 11 Create consensus seq with iVar

# input files: SRR22865223_primertrim_sorted.bam
# output files: SRR22865223_consensus.qual.txt, SRR22865223_consensus.fa
# primertrim_sorted_BAM_file=${1}
# prefix_out=${2}
# min depth to call consensus
# min_depth=${3}
# consensus_seq=${4}

set -euxo pipefail

if [[ "$#" -ne 3 ]]; then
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

# Check that min_depth is a positive integer
if [[ ${3} =~ ^[1-9][0-9]*$ ]]; then
    echo "The number is a positive integer."
else
    echo "The number is not a positive integer."
    exit 1
fi

samtools mpileup -A -Q 0 ${1} | ivar consensus -p ${2} -q 10 -t 0 -m ${3} 

# > ${4}
