#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${HERE}/../000.config.sh"

status="NOT_SUBMITTED"

if [[ -f "${RUN_DIR}/.submitted" ]]; then status="SUBMITTED"; fi
if [[ -f "${RUN_DIR}/.started" ]]; then status="STARTED_OR_INTERRUPTED"; fi
if [[ -f "${RUN_DIR}/.failed" ]]; then status="FAILED"; fi
if [[ -f "${RUN_DIR}/.success" ]]; then status="SUCCESS"; fi

job="none"

if [[ -s "${RUN_DIR}/.submitted" ]]; then
    job="$(cat "${RUN_DIR}/.submitted")"

    if [[ "${status}" != "SUCCESS" && "${status}" != "FAILED" ]]; then
        if command -v squeue >/dev/null 2>&1; then
            queue_state="$(
                squeue -h -j "${job}" -o '%T' 2>/dev/null | head -1 || true
            )"
            if [[ -n "${queue_state}" ]]; then
                status="${queue_state}"
            fi
        fi
    fi
fi

molecules=0
if [[ -s "${FINAL_MOL2}" ]]; then
    molecules="$(LC_ALL=C grep -c '^@<TRIPOS>MOLECULE' "${FINAL_MOL2}" || true)"
fi

printf 'System: %s\nStatus: %s\nJob: %s\nAnchors requested: %s\n' \
    "${SYSTEM_NAME}" "${status}" "${job}" "${EXPECTED_ANCHORS}"

printf 'Completed molecule records written: %s\n' "${molecules}"
printf 'MOL2: %s\n' "${FINAL_MOL2}"

if [[ "${status}" != "SUCCESS" ]]; then
    echo "Partial MOL2 output must not be treated as a completed dataset."
fi
