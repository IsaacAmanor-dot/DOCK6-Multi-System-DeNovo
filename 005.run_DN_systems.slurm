#!/bin/bash

#SBATCH --partition=rn-long-40core
#SBATCH --time=8-00:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=40
#SBATCH --job-name=DN_data

set -uo pipefail

WORKFLOW_DIR="${WORKFLOW_DIR:-${SLURM_SUBMIT_DIR:-$(pwd)}}"
source "${WORKFLOW_DIR}/000.config.sh"

ARRAY_ID="${SLURM_ARRAY_TASK_ID:-}"
TASKS_PER_NODE="${TASKS_PER_NODE:-40}"

if [[ -z "${ARRAY_ID}" ]]; then
    echo "ERROR: No SLURM array task ID was detected."
    exit 1
fi

if [[ ! -s "${TASK_LIST}" ]]; then
    echo "ERROR: Task list not found:"
    echo "${TASK_LIST}"
    exit 1
fi

START_TASK=$(( (ARRAY_ID - 1) * TASKS_PER_NODE + 1 ))
END_TASK=$(( ARRAY_ID * TASKS_PER_NODE ))

TOTAL_TASKS=$(awk 'END {print NR - 1}' "${TASK_LIST}")

if [[ "${END_TASK}" -gt "${TOTAL_TASKS}" ]]; then
    END_TASK="${TOTAL_TASKS}"
fi

if [[ "${START_TASK}" -gt "${TOTAL_TASKS}" ]]; then
    echo "ERROR: Array element ${ARRAY_ID} has no assigned tasks."
    exit 1
fi

CHUNK_DIR="${LOG_DIR}/chunks"
mkdir -p "${CHUNK_DIR}"

CHUNK_OUT="${CHUNK_DIR}/chunk_${ARRAY_ID}.out"

: > "${CHUNK_OUT}"

exec > >(tee -a "${CHUNK_OUT}") 2>&1

echo "SLURM job: ${SLURM_JOB_ID:-unknown}"
echo "Array element: ${ARRAY_ID}"
echo "Node: $(hostname)"
echo "CPUs allocated: ${SLURM_CPUS_PER_TASK:-1}"
echo "Tasks per node: ${TASKS_PER_NODE}"
echo "Task range: ${START_TASK}-${END_TASK}"
echo

PIDS=()
ACTIVE_TASKS=()

for ((TASK_ID=START_TASK; TASK_ID<=END_TASK; TASK_ID++)); do
    echo "Launching task ${TASK_ID}"

    bash "${WORKFLOW_DIR}/004.run_one_task.slurm" "${TASK_ID}" &

    PIDS+=("$!")
    ACTIVE_TASKS+=("${TASK_ID}")
done

N_LAUNCHED=${#PIDS[@]}

echo
echo "Launched ${N_LAUNCHED} DN calculations concurrently on $(hostname)."
echo

FAILURES=0

for I in "${!PIDS[@]}"; do
    PID="${PIDS[$I]}"
    TASK_ID="${ACTIVE_TASKS[$I]}"

    if wait "${PID}"; then
        echo "Task ${TASK_ID} completed successfully."
    else
        echo "Task ${TASK_ID} failed."
        FAILURES=$((FAILURES + 1))
    fi
done

echo
echo "Finished array element: ${ARRAY_ID}"
echo "Tasks launched: ${N_LAUNCHED}"
echo "Failed calculations: ${FAILURES}"

if [[ "${FAILURES}" -gt 0 ]]; then
    exit 1
fi

exit 0
