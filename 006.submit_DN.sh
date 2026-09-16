#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/000.config.sh"

TASKS_PER_NODE=40
MAX_NODES="${1:-4}"

if [[ ! -s "${TASK_LIST}" ]]; then
    echo "Missing ${TASK_LIST}"
    echo "Run 003.make_task_list.sh first."
    exit 1
fi

if ! command -v sbatch >/dev/null 2>&1; then
    echo "ERROR: sbatch was not found."
    exit 1
fi

if [[ ! -s "${WORK_ROOT}/005.run_DN_systems.slurm" ]]; then
    echo "Missing 005.run_DN_systems.slurm"
    exit 1
fi

if ! [[ "${MAX_NODES}" =~ ^[1-9][0-9]*$ ]]; then
    echo "ERROR: Maximum concurrent nodes must be a positive integer."
    exit 1
fi

mkdir -p "${LOG_DIR}"
mkdir -p "${LOG_DIR}/chunks"

N_TASKS=$(awk 'END {print NR - 1}' "${TASK_LIST}")

if [[ "${N_TASKS}" -lt 1 ]]; then
    echo "ERROR: No DN calculations were found."
    exit 1
fi

N_CHUNKS=$(( (N_TASKS + TASKS_PER_NODE - 1) / TASKS_PER_NODE ))

ARRAY_SPEC="1-${N_CHUNKS}%${MAX_NODES}"

echo "DN calculations: ${N_TASKS}"
echo "Calculations per node: ${TASKS_PER_NODE}"
echo "Required node chunks: ${N_CHUNKS}"
echo "Maximum concurrent nodes: ${MAX_NODES}"
echo "SLURM array: ${ARRAY_SPEC}"
echo

sbatch \
    --array="${ARRAY_SPEC}" \
    --output="${LOG_DIR}/DN_%A_%a.out" \
    --export="ALL,WORKFLOW_DIR=${WORK_ROOT},TASKS_PER_NODE=${TASKS_PER_NODE}" \
    "${WORK_ROOT}/005.run_DN_systems.slurm"
