#!/bin/bash
set -euo pipefail

# Helper script to run any CUDA file on GKE
# Usage: ./run-cuda.sh labs/01-shared-memory/shared_memory.cu

if [ $# -lt 1 ]; then
    echo "Usage: $0 <cuda-file.cu> [job-name]"
    echo "Example: $0 labs/01-shared-memory/shared_memory.cu"
    exit 1
fi

readonly CUDA_FILE="$1"
readonly JOB_NAME="${2:-cuda-$(basename "${CUDA_FILE}" .cu | tr '_' '-')}"
readonly CONFIGMAP_NAME="cuda-source-${JOB_NAME}"

if [ ! -f "${CUDA_FILE}" ]; then
    echo "Error: File ${CUDA_FILE} not found"
    exit 1
fi

echo "Running CUDA file: ${CUDA_FILE}"
echo "Job name: ${JOB_NAME}"
echo ""

# Create ConfigMap with source code
echo "[1/3] Creating ConfigMap with source code..."
kubectl create configmap "${CONFIGMAP_NAME}" \
    --from-file=main.cu="${CUDA_FILE}" \
    --dry-run=client -o yaml | kubectl apply -f -

# Generate job manifest
echo "[2/3] Creating Kubernetes Job..."
cat <<EOF | kubectl apply -f -
apiVersion: batch/v1
kind: Job
metadata:
  name: ${JOB_NAME}
spec:
  template:
    metadata:
      labels:
        app: cuda-lab
    spec:
      restartPolicy: Never
      
      nodeSelector:
        cloud.google.com/gke-accelerator: nvidia-tesla-t4
      
      tolerations:
      - key: nvidia.com/gpu
        operator: Equal
        value: present
        effect: NoSchedule
      
      containers:
      - name: cuda-runner
        image: us-central1-docker.pkg.dev/project-70f3c2b9-8f91-41f7-b5c/containers/cuda-base:latest
        
        env:
        - name: CUDA_FILE
          value: "main.cu"
        
        volumeMounts:
        - name: source-code
          mountPath: /app
          readOnly: true
        
        resources:
          requests:
            nvidia.com/gpu: 1
            memory: "2Gi"
            cpu: "1000m"
          limits:
            nvidia.com/gpu: 1
            memory: "4Gi"
            cpu: "2000m"
        
        securityContext:
          runAsNonRoot: false
          allowPrivilegeEscalation: false
          capabilities:
            drop:
            - ALL
      
      volumes:
      - name: source-code
        configMap:
          name: ${CONFIGMAP_NAME}
  
  backoffLimit: 2
EOF

echo ""
echo "[3/3] Job created! Use these commands:"
echo ""
echo "  # Watch GPU node being created (takes 2 - 5 minutes)"
echo "  kubectl get nodes -w"
echo ""
echo "  # Watch job status"
echo "  kubectl get jobs ${JOB_NAME} -w"
echo ""
echo "  # View pod logs"
echo "  kubectl logs -l app=cuda-lab -f"
echo ""
echo "  # Cleanup"
echo "  kubectl delete job ${JOB_NAME}"
echo "  kubectl delete configmap ${CONFIGMAP_NAME}"
echo ""
