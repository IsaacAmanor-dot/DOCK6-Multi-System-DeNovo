#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${HERE}/../000.config.sh"

if [[ "${1:-}" != "" && "${1:-}" != "--dry-run" ]]; then
    echo "Usage: bash zzz.scripts/003.submit.sh [--dry-run]" >&2
    exit 2
fi

if [[ ! -s "${RUN_INPUT}" ]]; then
    echo "ERROR: run zzz.scripts/001.prepare.sh first." >&2
    exit 1
fi

if [[ -e "${RUN_DIR}/.submitted" || -e "${RUN_DIR}/.started" \
   || -e "${RUN_OUTPUT}" || -e "${FINAL_MOL2}" ]]; then
    echo "ERROR: job already submitted or started." >&2
    exit 1
fi

args=(
    --parsable
    --partition="${SLURM_PARTITION}"
    --time="${SLURM_TIME}"
    --nodes=1
    --ntasks=1
    --cpus-per-task="${SLURM_CPUS}"
    --mem="${SLURM_MEM}"
    --job-name=VoxBirch_DN382
    --output="${RUN_DIR}/slurm/DN_%j.out"
    --export="ALL,WORK_ROOT=${WORK_ROOT}"
)

if [[ "${1:-}" == "--dry-run" ]]; then
    printf 'sbatch '
    printf '%q ' "${args[@]}" "${SCRIPTS_DIR}/002.run.slurm"
    echo
    exit 0
fi

command -v sbatch >/dev/null || {
    echo "ERROR: sbatch command not found." >&2
    exit 1
}

job_id="$(sbatch "${args[@]}" "${SCRIPTS_DIR}/002.run.slurm")"
job_id="${job_id%%;*}"
printf '%s\n' "${job_id}" > "${RUN_DIR}/.submitted"
printf 'Submitted job %s\n' "${job_id}"
