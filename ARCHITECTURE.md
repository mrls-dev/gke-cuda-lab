# CUDA Lab Architecture

## Problem

Building 100+ Docker images (one per CUDA example) doesn't scale.

## Solution: Runtime Compilation

One base image with CUDA compiler. Compile .cu files at runtime via Kubernetes ConfigMaps.

### Architecture Flow

```
Base Image (cuda-base:latest)
  - CUDA toolkit 12.6.1
  - nvcc compiler
  - Compilation script
         |
         v
ConfigMap (cuda-source-*)
  - Contains .cu source code
  - Mounted into pod
         |
         v
Container Runtime
  1. Mount source from ConfigMap
  2. Compile with nvcc
  3. Execute binary
  4. Output results
```

### Advantages

- One image for all examples
- No rebuilds when adding .cu files
- Fast iteration (just create ConfigMap + Job)
- Small overhead (1-2 second compile time)

### Usage

```bash
# One-time: Build base image
./build-base.sh

# Run any CUDA file (no rebuilds)
./run-cuda.sh labs/01-shared-memory/shared_memory.cu
./run-cuda.sh labs/02-your-new-lab/example.cu
./run-cuda.sh labs/03-another-lab/code.cu
```

### When to Use

- Learning labs
- Rapid prototyping
- Small to medium CUDA files
- Development environment

## Alternative: Multi-Stage Builds

For production deployments, use multi-stage Dockerfiles to build optimized images:

```dockerfile
# Stage 1: Build
FROM nvidia/cuda:12.6.1-devel-ubuntu22.04 AS builder
WORKDIR /build
COPY *.cu .
RUN nvcc -o program main.cu

# Stage 2: Runtime
FROM nvidia/cuda:12.6.1-base-ubuntu22.04
WORKDIR /app
COPY --from=builder /build/program .
CMD ["./program"]
```

Advantages: Smaller images, production-ready
Disadvantages: One image per example, requires rebuilds

## Comparison

| Approach | Images | Rebuild | Best For |
|----------|--------|---------|----------|
| Runtime Compilation | 1 | No | Labs, Learning |
| Multi-Stage | Many | Yes | Production |

## Files

- `Dockerfile.base` - Base image with CUDA toolkit
- `entrypoint.sh` - Compile and run script
- `build-base.sh` - Build base image (one-time)
- `run-cuda.sh` - Run any .cu file

## Directory Structure

```
nvidia/gke-cuda-lab/
├── Dockerfile.base
├── entrypoint.sh
├── build-base.sh
├── run-cuda.sh
└── labs/
    ├── 01-shared-memory/
    │   └── shared_memory.cu
    └── ... (add more labs as needed)
```
