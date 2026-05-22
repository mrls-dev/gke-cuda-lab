#!/bin/bash
set -euo pipefail

readonly PROJECT_ID="project-70f3c2b9-8f91-41f7-b5c"
readonly REGION="us-central1"
readonly REGISTRY="${REGION}-docker.pkg.dev"
readonly IMAGE_NAME="cuda-base"
readonly IMAGE_TAG="latest"
readonly FULL_IMAGE="${REGISTRY}/${PROJECT_ID}/containers/${IMAGE_NAME}:${IMAGE_TAG}"

echo "Building CUDA Base Image - One-Time Setup"
echo "=========================================="
echo ""

echo "[1/5] Creating Artifact Registry repository (if needed)..."
if gcloud artifacts repositories describe containers \
  --location="${REGION}" \
  --project="${PROJECT_ID}" &>/dev/null; then
  echo "Repository already exists"
else
  gcloud artifacts repositories create containers \
    --repository-format=docker \
    --location="${REGION}" \
    --project="${PROJECT_ID}"
  echo "Repository created"
fi

echo ""
echo "[2/5] Configuring Docker authentication..."
gcloud auth configure-docker "${REGISTRY}" --quiet

echo ""
echo "[3/5] Building base image (this may take a few minutes)..."
docker build --platform linux/amd64 -f Dockerfile.base -t "${FULL_IMAGE}" .

echo ""
echo "[4/5] Pushing to Artifact Registry..."
docker push "${FULL_IMAGE}"

echo ""
echo "[5/5] Installing NVIDIA GPU device plugin (if not already installed)..."
kubectl apply -f https://raw.githubusercontent.com/GoogleCloudPlatform/container-engine-accelerators/master/nvidia-driver-installer/cos/daemonset-preloaded.yaml

echo ""
echo "Base image ready: ${FULL_IMAGE}"
echo ""
echo "Now you can run ANY CUDA file without rebuilding:"
echo "  ./run-cuda.sh labs/01-shared-memory/shared_memory.cu"
echo "  ./run-cuda.sh your-new-lab.cu"
echo ""
