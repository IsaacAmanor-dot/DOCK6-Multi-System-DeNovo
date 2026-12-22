#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${HERE}/../000.config.sh"

if [[ ! -f "${RUN_DIR}/.success" ]]; then
    echo "ERROR: DOCK run must finish before analysis." >&2
    exit 1
fi

command -v sbatch >/dev/null || {
    echo "ERROR: sbatch unavailable" >&2
    exit 1
}

mkdir -p "${RUN_DIR}/slurm" "${PLOT_DIR}"

sbatch \
    --partition="${SLURM_PARTITION}" \
    --time="${ANALYSIS_TIME}" \
    --nodes=1 \
    --ntasks=1 \
    --cpus-per-task=1 \
    --mem="${ANALYSIS_MEM}" \
    --job-name=VoxBirch_KDE \
    --output="${RUN_DIR}/slurm/KDE_%j.out" \
    --export="ALL,WORK_ROOT=${WORK_ROOT}" \
    "${SCRIPTS_DIR}/007.analyze.slurm"
