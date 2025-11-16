#!/bin/bash

# 11 Create consensus seq with iVar

# input files: SRR22865223_primertrim_sorted.bam
# output files: SRR22865223_consensus.qual.txt, SRR22865223_consensus.fa
# primertrim_sorted_BAM_file=${1}
# prefix_out=${2}

set -euxo pipefail

if [[ "$#" -ne 2 ]]; then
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

samtools mpileup --count-orphans --no-BAQ --max-depth 0 --min-BQ 0 -aa ${1} | ivar consensus -p ${2} -q 20 -t 0.6 -m 10 -n N
