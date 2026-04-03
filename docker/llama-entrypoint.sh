#!/usr/bin/env bash

set -euo pipefail

MODEL_PATH="${MODEL_PATH:-}"
HOST="${HOST:-0.0.0.0}"
PORT="${PORT:-8080}"
ALIAS="${MODEL_ALIAS:-turboquant}"
CACHE_TYPE_K="${CACHE_TYPE_K:-q8_0}"
CACHE_TYPE_V="${CACHE_TYPE_V:-turbo4}"
CONTEXT_SIZE="${CONTEXT_SIZE:-8192}"
GPU_LAYERS="${GPU_LAYERS:--1}"
PARALLEL="${PARALLEL:-1}"
FLASH_ATTN="${FLASH_ATTN:-on}"
METRICS="${METRICS:-1}"
JINJA="${JINJA:-1}"
NO_WARMUP="${NO_WARMUP:-1}"
EXTRA_ARGS="${EXTRA_ARGS:-}"

if [[ -z "${MODEL_PATH}" ]]; then
    echo "MODEL_PATH is required" >&2
    exit 1
fi

if [[ ! -f "${MODEL_PATH}" ]]; then
    echo "Model not found: ${MODEL_PATH}" >&2
    exit 1
fi

ARGS=(
    -m "${MODEL_PATH}"
    --host "${HOST}"
    --port "${PORT}"
    --alias "${ALIAS}"
    --cache-type-k "${CACHE_TYPE_K}"
    --cache-type-v "${CACHE_TYPE_V}"
    -c "${CONTEXT_SIZE}"
    -ngl "${GPU_LAYERS}"
    -np "${PARALLEL}"
)

if [[ "${FLASH_ATTN}" == "1" || "${FLASH_ATTN}" == "on" || "${FLASH_ATTN}" == "true" ]]; then
    ARGS+=( -fa on )
fi

if [[ "${METRICS}" == "1" || "${METRICS}" == "on" || "${METRICS}" == "true" ]]; then
    ARGS+=( --metrics )
fi

if [[ "${JINJA}" == "1" || "${JINJA}" == "on" || "${JINJA}" == "true" ]]; then
    ARGS+=( --jinja )
fi

if [[ "${NO_WARMUP}" == "1" || "${NO_WARMUP}" == "on" || "${NO_WARMUP}" == "true" ]]; then
    ARGS+=( --no-warmup )
fi

if [[ -n "${EXTRA_ARGS}" ]]; then
    read -r -a EXTRA_ARR <<< "${EXTRA_ARGS}"
    ARGS+=( "${EXTRA_ARR[@]}" )
fi

exec /app/llama-server "${ARGS[@]}"
