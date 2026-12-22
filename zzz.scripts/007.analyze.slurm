#!/bin/bash
set -euo pipefail
source "${WORK_ROOT:?WORK_ROOT not exported}/000.config.sh"

set -a
source "${WORK_ROOT}/000.config.sh"
set +a

python3 "${SCRIPTS_DIR}/005.analyze.py"
