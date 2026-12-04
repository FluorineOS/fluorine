#!/usr/bin/env bash
set -euo pipefail

# Compare two captured surface sets without treating every changed pixel as a
# regression. The script produces a per-surface difference image, a changed
# pixel count, and a summary for a human to review.
#
# Usage: bash tests/visual/compare.sh BASELINE_DIR CURRENT_DIR OUTPUT_DIR
#
# Requires ImageMagick's `compare` (the same tool used to capture the QEMU
# screenshots). A difference is evidence, not an automatic failure: moving
# content can be intentional. Missing surfaces are a hard failure.

baseline=${1:?usage: compare.sh BASELINE_DIR CURRENT_DIR OUTPUT_DIR}
current=${2:?usage: compare.sh BASELINE_DIR CURRENT_DIR OUTPUT_DIR}
out=${3:?usage: compare.sh BASELINE_DIR CURRENT_DIR OUTPUT_DIR}

command -v compare >/dev/null 2>&1 || {
    printf 'SKIP  ImageMagick compare is not installed\n'
    exit 2
}

mkdir -p "${out}"
summary="${out}/summary.tsv"
printf 'surface\tchanged_pixels\tresult\n' >"${summary}"

missing=0
for path in "${baseline}"/*.png; do
    [ -e "${path}" ] || continue
    name=$(basename "${path}" .png)
    candidate="${current}/${name}.png"
    if [ ! -f "${candidate}" ]; then
        printf '%s\t-\tMISSING\n' "${name}" >>"${summary}"
        missing=1
        continue
    fi

    metric_file="${out}/${name}.metric"
    diff_file="${out}/diff-${name}.png"
    # `compare` exits 1 when the images differ. Capture the metric without
    # letting that expected status stop the loop.
    compare -metric AE "${path}" "${candidate}" "${diff_file}" 2>"${metric_file}" || true
    changed=$(awk '{printf "%.0f", $1}' "${metric_file}")
    printf '%s\t%s\tDIFF\n' "${name}" "${changed:-unknown}" >>"${summary}"
done

printf '\nSurface comparison written to %s\n' "${out}"
printf 'Review the diff images and the summary; a pixel difference is not by itself a defect.\n'
if [ "${missing}" -ne 0 ]; then
    printf 'FAIL  one or more baseline surfaces have no current capture\n'
    exit 1
fi
