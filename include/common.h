#pragma once

#ifndef COMMON_H
#define COMMON_H

#define CUDA_CHECK(err)                                                        \
  {                                                                            \
    cudaError_t e = (err);                                                     \
    if (e != cudaSuccess) {                                                    \
      fprintf(stderr, "CUDA err %s:%d: %s\n", __FILE__, __LINE__,              \
              cudaGetErrorString(e));                                          \
      exit(1);                                                                 \
    }                                                                          \
  }

#endif
