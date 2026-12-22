#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${HERE}/../000.config.sh"

if [[ ! -x "${DOCK_BIN}" ]]; then
    echo "ERROR: DOCK executable missing: ${DOCK_BIN}" >&2
    exit 1
fi

for file in \
    "${SPHERE_FILE}" "${GRID_PREFIX}.bmp" "${GRID_PREFIX}.nrg" \
    "${HMS_REF_FILE}" "${SCAFFOLD_LIBRARY}" "${LINKER_LIBRARY}" \
    "${SIDECHAIN_LIBRARY}" "${TORENV_TABLE}" "${VDW_DEFN_FILE}" \
    "${FLEX_DEFN_FILE}" "${FLEX_DRIVE_FILE}"; do

    if [[ ! -s "${file}" ]]; then
        echo "ERROR: required input missing or empty: ${file}" >&2
        exit 1
    fi
done

count_fragments() {
    local number
    number="$(LC_ALL=C grep -c '^@<TRIPOS>MOLECULE' "$1" || true)"
    printf '%s' "${number:-0}"
}

scaffolds="$(count_fragments "${SCAFFOLD_LIBRARY}")"
linkers="$(count_fragments "${LINKER_LIBRARY}")"
sidechains="$(count_fragments "${SIDECHAIN_LIBRARY}")"
fragment_total=$((scaffolds + linkers + sidechains))

printf 'System: %s\n' "${SYSTEM_NAME}"
printf 'Fragment pool: %s scaffolds + %s linkers + %s sidechains = %s\n' \
    "${scaffolds}" "${linkers}" "${sidechains}" "${fragment_total}"
printf 'Requested unique anchors: %s\n' "${EXPECTED_ANCHORS}"

if (( fragment_total < EXPECTED_ANCHORS )); then
    echo "ERROR: fewer than ${EXPECTED_ANCHORS} fragments available." >&2
    exit 1
fi

if (( fragment_total > EXPECTED_ANCHORS )); then
    echo "NOTE: DOCK6 will retain 382 fragments after internal sorting."
fi

if [[ -e "${RUN_OUTPUT}" || -e "${FINAL_MOL2}" \
   || -e "${RUN_DIR}/.submitted" || -e "${RUN_DIR}/.started" ]]; then
    echo "ERROR: previous calculation detected; refusing to reset inputs." >&2
    exit 1
fi

mkdir -p "${RUN_DIR}" "${RUN_DIR}/slurm" "${ANALYSIS_DIR}" "${PLOT_DIR}"

printf '%s\n' "${DN_INPUT_TEMPLATE}" > "${RUN_INPUT}"

awk '
    $1 == "dn_user_specified_anchor" && $2 == "no" { user++ }
    $1 == "dn_unique_anchors" && $2 == "382" { n++ }
    $1 == "dn_random_root_selection" && $2 == "no" { random++ }
    END { exit !(user == 1 && n == 1 && random == 1) }
' "${RUN_INPUT}" || {
    echo "ERROR: incorrect anchor-selection settings." >&2
    exit 1
}

printf '%s\n' "${DOCK_BIN}" > "${RUN_DIR}/dock_binary.txt"
printf 'scaffolds\t%s\nlinkers\t%s\nsidechains\t%s\ntotal\t%s\n' \
    "${scaffolds}" "${linkers}" "${sidechains}" "${fragment_total}" \
    > "${RUN_DIR}/fragment_counts.tsv"

sha256sum "${RUN_INPUT}" > "${RUN_DIR}/input.sha256"

echo "Prepared one DOCK6 calculation: ${RUN_INPUT}"
