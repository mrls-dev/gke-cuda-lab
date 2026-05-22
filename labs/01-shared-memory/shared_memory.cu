#include <cuda_runtime.h>
#include <iostream>

// Kernel
__global__ void example_syncthreads(int* input_data, int* output_data)
{
    __shared__ int shared_data[128];

    // Copy from global memory to shared memory
    shared_data[threadIdx.x] = input_data[threadIdx.x];

    // Wait until all threads finish writing
    __syncthreads();

    // Thread 0 computes sum
    if (threadIdx.x == 0)
    {
        int sum = 0;

        for (int i = 0; i < blockDim.x; ++i)
        {
            sum += shared_data[i];
        }

        output_data[blockIdx.x] = sum;
    }
}

int main()
{
    const int THREADS = 128;
    const int SIZE = THREADS * sizeof(int);

    // Host memory
    int h_input[THREADS];
    int h_output[1];

    // Initialize input data
    for (int i = 0; i < THREADS; i++)
    {
        h_input[i] = 1;
    }

    // Device memory
    int* d_input;
    int* d_output;

    cudaMalloc(&d_input, SIZE);
    cudaMalloc(&d_output, sizeof(int));

    // Copy input to GPU
    cudaMemcpy(d_input, h_input, SIZE, cudaMemcpyHostToDevice);

    // Launch kernel
    example_syncthreads<<<1, THREADS>>>(d_input, d_output);

    // Wait for GPU to finish
    cudaDeviceSynchronize();

    // Copy result back to CPU
    cudaMemcpy(h_output, d_output, sizeof(int), cudaMemcpyDeviceToHost);

    // Print result
    std::cout << "Sum = " << h_output[0] << std::endl;

    // Cleanup
    cudaFree(d_input);
    cudaFree(d_output);

    return 0;
}
