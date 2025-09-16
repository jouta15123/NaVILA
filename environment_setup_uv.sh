#!/usr/bin/env bash

set -euo pipefail

ENV_DIR="${1:-.venv}"
PYTHON_VERSION="${PYTHON_VERSION:-3.10}"
PYTHON_SPEC="${PYTHON_SPEC:-python${PYTHON_VERSION}}"

if ! command -v uv >/dev/null 2>&1; then
    echo "uv is required but was not found on PATH. Install uv from https://docs.astral.sh/uv/ before running this script." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

if [ ! -d "${ENV_DIR}" ]; then
    uv venv "${ENV_DIR}" --python "${PYTHON_SPEC}"
fi

PYTHON_BIN="${SCRIPT_DIR}/${ENV_DIR}/bin/python"
if [ ! -x "${PYTHON_BIN}" ]; then
    echo "Python interpreter not found at ${PYTHON_BIN}." >&2
    exit 1
fi

uv pip install --python "${PYTHON_BIN}" --upgrade pip
uv pip install --python "${PYTHON_BIN}" setuptools wheel

uv pip install --python "${PYTHON_BIN}" -e ".[eval]"

uv pip install --python "${PYTHON_BIN}" https://github.com/Dao-AILab/flash-attention/releases/download/v2.5.8/flash_attn-2.5.8+cu122torch2.3cxx11abiFALSE-cp310-cp310-linux_x86_64.whl
uv pip install --python "${PYTHON_BIN}" git+https://github.com/huggingface/transformers@v4.37.2
uv pip install --python "${PYTHON_BIN}" webdataset==0.1.103

SITE_PACKAGES="$(${PYTHON_BIN} -c 'import site; print(site.getsitepackages()[0])')"
if [ -d "${SITE_PACKAGES}/transformers" ]; then
    cp -rv ./llava/train/transformers_replace/* "${SITE_PACKAGES}/transformers/"
fi
if [ -d "${SITE_PACKAGES}/deepspeed" ]; then
    cp -rv ./llava/train/deepspeed_replace/* "${SITE_PACKAGES}/deepspeed/"
fi

if [ -f evaluation/scripts/habitat_sim_autofix.py ]; then
    if ! "${PYTHON_BIN}" evaluation/scripts/habitat_sim_autofix.py; then
        echo "Skipping habitat_sim autofix; install Habitat-Sim first and rerun the script." >&2
    fi
fi

echo
cat <<MSG
uv environment setup complete.
Activate it with:
  source ${ENV_DIR}/bin/activate

Remember to build/install Habitat-Lab and Habitat-Sim (v0.1.7) separately, then rerun the autofix script if needed:
  python evaluation/scripts/habitat_sim_autofix.py
MSG
