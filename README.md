# GKE CUDA Lab

CUDA examples for learning GPU programming on Google Kubernetes Engine.

## Overview

Run CUDA workloads on GKE with NVIDIA Tesla T4 GPUs. Uses runtime compilation - one base image for all examples.

## Prerequisites

- GKE cluster with GPU node pool (see `../../gcp/infra/terraform-gcp-gke/`)
- Docker installed
- kubectl configured
- Google Cloud Artifact Registry

## Quick Start

```bash
# One-time setup (build base image, install GPU drivers)
./build-base.sh

# Run any CUDA example
./run-cuda.sh labs/01-shared-memory/shared_memory.cu

# Watch job
kubectl get jobs -w

# View results
kubectl logs -l app=cuda-lab

# Cleanup
kubectl delete job cuda-shared-memory
```

## How It Works

1. Base image contains CUDA toolkit and compiler
2. CUDA source code stored in ConfigMap
3. Container compiles .cu file at runtime (1-2 seconds)
4. Binary executes on GPU
5. Results output to logs

See [ARCHITECTURE.md](ARCHITECTURE.md) for details.

## Adding New Labs

```bash
# Create your CUDA file
cat > labs/04-new-example/example.cu << 'EOC'
#include <cuda_runtime.h>
#include <iostream>

__global__ void kernel() {
    printf("Hello from GPU\n");
}

int main() {
    kernel<<<1, 1>>>();
    cudaDeviceSynchronize();
    return 0;
}
EOC

# Run it (no Docker rebuild needed!)
./run-cuda.sh labs/04-new-example/example.cu
```

## GPU Autoscaling

- GPU nodes: 0 to 3 (auto-scale)
- Startup: 2-5 minutes
- Scale down: ~10 minutes after idle
- Cost: $0.40/hour (preemptible T4)

## Troubleshooting

### Pod Pending

```bash
kubectl describe pod -l app=cuda-lab

# Common: GPU node still starting (wait 2-5 min)
```

### Image Pull Error

```bash
# Grant GKE permission to Artifact Registry
gcloud artifacts repositories add-iam-policy-binding containers \
  --location=us-central1 \
  --member=serviceAccount:123485395082-compute@developer.gserviceaccount.com \
  --role=roles/artifactregistry.reader \
  --project=project-70f3c2b9-8f91-41f7-b5c
```

### Platform Mismatch

Error: "no match for platform"

Solution: Image built on Mac (ARM) but GKE needs x86_64
```bash
# Rebuild base image (build-base.sh already uses --platform linux/amd64)
./build-base.sh
```

### Check GPU Status

```bash
# List GPU nodes
kubectl get nodes -L cloud.google.com/gke-accelerator

# Check GPU device plugin
kubectl get daemonset -n kube-system nvidia-gpu-device-plugin

# Run nvidia-smi on GPU node
GPU_NODE=$(kubectl get nodes -l cloud.google.com/gke-accelerator=nvidia-tesla-t4 -o jsonpath='{.items[0].metadata.name}')
kubectl debug node/$GPU_NODE -it --image=nvidia/cuda:12.6.1-base-ubuntu22.04 -- nvidia-smi
```

## Files

- `Dockerfile.base` - Base CUDA image
- `entrypoint.sh` - Compile and run script
- `build-base.sh` - One-time setup
- `run-cuda.sh` - Run any .cu file
- `ARCHITECTURE.md` - Architecture guide

## Labs

### 01-shared-memory

Demonstrates shared memory and thread synchronization with `__syncthreads()`.

Expected output: `Sum = 128`

## Resources

- Infrastructure: `../../gcp/infra/terraform-gcp-gke/`
- [NVIDIA CUDA Docs](https://docs.nvidia.com/cuda/)
- [GKE GPU Guide](https://cloud.google.com/kubernetes-engine/docs/how-to/gpus)
