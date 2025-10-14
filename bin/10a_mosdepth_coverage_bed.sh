#!/bin/bash

# Wrapper script to run mosdepth on all BAM files in a single run's pubdir
# Usage: ./10a_mosdepth_coverage_wrapper.sh <pubdir_path> <output_dir> <window_size_or_bed> <threads> <depth_thresholds>

set -euo pipefail

# Check arguments
if [[ "$#" -ne 5 ]]; then
    echo "Usage: $0 <pubdir_path> <output_dir> <window_size_or_bed> <threads> <depth_thresholds>"
    echo "Example (with window): $0 /home/ec2-user/SageMaker/mnt/rsv/validation/20251009_RSV_LOD_specificity_01/1772418/pubdir ./mosdepth_output 500 4 1,10,30,100"
    echo "Example (with BED):    $0 /home/ec2-user/SageMaker/mnt/rsv/validation/20251009_RSV_LOD_specificity_01/1772418/pubdir ./mosdepth_output /path/to/regions.bed 4 1,10,30,100"
    exit 1
fi

PUBDIR_PATH="${1}"
OUTPUT_DIR="${2}"
WINDOW_OR_BED="${3}"
THREADS="${4}"
THRESHOLDS="${5}"

# Create output directory if it doesn't exist
mkdir -p "${OUTPUT_DIR}"

# Check if pubdir path exists
if [[ ! -d "${PUBDIR_PATH}" ]]; then
    echo "Error: Pubdir path does not exist: ${PUBDIR_PATH}"
    exit 1
fi

# Validate window_or_bed parameter
if [[ "${WINDOW_OR_BED}" =~ ^[0-9]+$ ]]; then
    # It's a number (window size)
    echo "Using window size: ${WINDOW_OR_BED}"
elif [[ -f "${WINDOW_OR_BED}" ]]; then
    # It's a file (BED file)
    echo "Using BED file: ${WINDOW_OR_BED}"
else
    echo "Error: Window size must be an integer or a valid BED file path"
    exit 1
fi

echo "Searching for BAM files in pubdir: ${PUBDIR_PATH}"
echo "Output directory: ${OUTPUT_DIR}"
echo "Threads: ${THREADS}"
echo "Depth thresholds: ${THRESHOLDS}"
echo "----------------------------------------"

# Find all BAM files matching the pattern within pubdir
BAM_COUNT=0
PROCESSED=0
FAILED=0

# First, test if find command works
echo "Testing find command..."
find "${PUBDIR_PATH}" -type f -name "*_ivartrim_sort.bam" | head -3
echo "Find test complete."
echo ""

# Search for all *_ivartrim_sort.bam files in sample_name/bam/ subdirectories
while IFS= read -r -d '' bam_file; do
    ((BAM_COUNT++))

    # Extract sample name from path
    # From: /pubdir/SAMPLE_NAME/bam/SAMPLE_NAME_ivartrim_sort.bam
    sample_dir=$(dirname "$(dirname "${bam_file}")")
    sample_name=$(basename "${sample_dir}")

    # Check if corresponding .bai index exists
    bai_file="${bam_file}.bai"
    if [[ ! -f "${bai_file}" ]]; then
        echo "WARNING: Index file missing for ${sample_name}: ${bai_file}"
        echo "Skipping ${sample_name}..."
        ((FAILED++))
        continue
    fi

    echo "Processing sample ${BAM_COUNT}: ${sample_name}"

    # Create sample-specific output directory
    sample_output_dir="${OUTPUT_DIR}/${sample_name}"
    mkdir -p "${sample_output_dir}"

    # Output prefix for mosdepth
    output_prefix="${sample_output_dir}/${sample_name}_mosdepth"

    # Run mosdepth
    if mosdepth --by "${WINDOW_OR_BED}" \
                --threads "${THREADS}" \
                --thresholds "${THRESHOLDS}" \
                "${output_prefix}" \
                "${bam_file}"; then
        echo "✓ Successfully processed: ${sample_name}"
        ((PROCESSED++))
    else
        echo "✗ Failed to process: ${sample_name}"
        ((FAILED++))
    fi

    echo "----------------------------------------"

done < <(find "${PUBDIR_PATH}" -type f -name "*_ivartrim_sort.bam" -print0)

# Summary
echo ""
echo "========================================"
echo "SUMMARY"
echo "========================================"
echo "Total BAM files found: ${BAM_COUNT}"
echo "Successfully processed: ${PROCESSED}"
echo "Failed: ${FAILED}"
echo "Output directory: ${OUTPUT_DIR}"
echo "========================================"
