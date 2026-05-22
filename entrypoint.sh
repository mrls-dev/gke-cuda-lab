#!/bin/bash
set -euo pipefail

readonly CUDA_FILE="${CUDA_FILE:-main.cu}"
readonly BINARY_NAME="${BINARY_NAME:-cuda_program}"

# Copy source to writable directory (ConfigMap is read-only)
cp "/app/${CUDA_FILE}" "/tmp/${CUDA_FILE}"
cd /tmp

echo "Compiling ${CUDA_FILE}..."
nvcc -o "${BINARY_NAME}" "${CUDA_FILE}"

echo "Running ${BINARY_NAME}..."
"./${BINARY_NAME}"
