#!/bin/bash
set -euo pipefail
source "${WORK_ROOT:?WORK_ROOT not exported}/000.config.sh"

if [[ ! -s "${RUN_INPUT}" || ! -x "${DOCK_BIN}" ]]; then
    echo "ERROR: missing DOCK input or executable." >&2
    exit 1
fi

if [[ -e "${RUN_OUTPUT}" || -e "${FINAL_MOL2}" \
   || -e "${RUN_DIR}/.success" ]]; then
    echo "ERROR: existing DOCK output; refusing to append." >&2
    exit 1
fi

cd "${RUN_DIR}"
export OMP_NUM_THREADS=1
export MKL_NUM_THREADS=1

printf 'job=%s\nnode=%s\nstarted=%s\n' \
    "${SLURM_JOB_ID:-manual}" "$(hostname)" "$(date -Is)" > .started

set +e
"${DOCK_BIN}" -i "${RUN_INPUT}" -o "${RUN_OUTPUT}"
exit_code=$?
set -e

printf '%s\n' "${exit_code}" > .exitcode

if [[ "${exit_code}" -eq 0 && -s "${FINAL_MOL2}" ]] \
    && LC_ALL=C grep -q '^@<TRIPOS>MOLECULE' "${FINAL_MOL2}"; then

    date -Is > .success
    rm -f .failed
    echo "DOCK6 completed successfully."
else
    date -Is > .failed
    echo "DOCK6 failed (exit code ${exit_code}) or generated no completed molecules." >&2
    exit 1
fi
