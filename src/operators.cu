#include "operators.h"

extern "C" {

__global__ void explicit_step(const double *T_old, double *T_new, int nz,
                                     int nx, double sx, double sz, double Ttop,
                                     double Tbot) {
  int j = blockIdx.x * blockDim.x + threadIdx.x;
  int i = blockIdx.y * blockDim.y + threadIdx.y;

  if (i >= nz || j >= nx)
    return;

  int idx = i * nx + j;

  if (i == 0) {
    T_new[idx] = Tbot;
    return;
  }
  if (i == nz - 1) {
    T_new[idx] = Ttop;
    return;
  }

  int jm1 = (j == 0) ? 1 : j - 1;
  int jp1 = (j == nx - 1) ? nx - 2 : j + 1;

  int ip1 = i + 1;
  int im1 = i - 1;

  double Tij = T_old[idx];
  double Tij_ip1 = T_old[ip1 * nx + j];
  double Tij_im1 = T_old[im1 * nx + j];
  double Tij_jp1 = T_old[i * nx + jp1];
  double Tij_jm1 = T_old[i * nx + jm1];

  double val = Tij + sx * (Tij_jp1 - 2.0L * Tij + Tij_jm1) +
               sz * (Tij_ip1 - 2.0L * Tij + Tij_im1);
  T_new[idx] = val;
}

__global__ void dirichlet_bounds(double *T, int nz, int nx,
                                              double Ttop, double Tbot) {
  int j = blockIdx.x * blockDim.x + threadIdx.x;
  if (j >= nx)
    return;
  T[0 * nx + j] = Tbot;
  T[(nz - 1) * nx + j] = Ttop;
}

__global__ void jacobi_iteration(const double *rhs,
                                        const double *T_old_guess,
                                        double *T_new_guess, int nz, int nx,
                                        double sx, double sz, double diag) {
  int j = blockIdx.x * blockDim.x + threadIdx.x;
  int i = blockIdx.y * blockDim.y + threadIdx.y;
  if (i >= nz || j >= nx)
    return;
  int idx = i * nx + j;

  if (i == 0 || i == nz - 1) {
    T_new_guess[idx] = rhs[idx];
    return;
  }

  int jm1 = (j == 0) ? 1 : j - 1;
  int jp1 = (j == nx - 1) ? nx - 2 : j + 1;
  int ip1 = i + 1;
  int im1 = i - 1;

  double sum = 0;
  sum += -sz * T_old_guess[ip1 * nx + j];
  sum += -sz * T_old_guess[im1 * nx + j];
  sum += -sx * T_old_guess[i * nx + jp1];
  sum += -sx * T_old_guess[i * nx + jm1];

  T_new_guess[idx] = (rhs[idx] - sum) / diag;
}

__global__ void residual(const double *T, const double *rhs,
                                double *resbuf, int nz, int nx, double sx,
                                double sz, double diag) {
  extern __shared__ double sdata[];

  int bx = blockIdx.x;
  int by = blockIdx.y;
  int bdx = blockDim.x;
  int bdy = blockDim.y;

  int j = bx * bdx + threadIdx.x;
  int i = by * bdy + threadIdx.y;
  int threadsPerBlock = bdx * bdy;

  double local = 0.0;

  if (i < nz && j < nx) {
    int idx = i * nx + j;
    if (i == 0 || i == nz - 1) {
      double diff = T[idx] - rhs[idx];
      local = diff * diff;
    } else {
      int jm1 = (j == 0) ? 1 : j - 1;
      int jp1 = (j == nx - 1) ? nx - 2 : j + 1;
      int ip1 = i + 1;
      int im1 = i - 1;
      double At = diag * T[idx] + (-sx) * (T[i * nx + jp1] + T[i * nx + jm1]) +
                  (-sz) * (T[ip1 * nx + j] + T[im1 * nx + j]);
      double diff = At - rhs[idx];
      local = diff * diff;
    }
  } else {
    local = 0.0;
  }

  int flat = threadIdx.y * bdx + threadIdx.x;
  sdata[flat] = local;
  __syncthreads();

  if (flat == 0) {
    double sum = 0;
    for (int k = 0; k < threadsPerBlock; ++k)
      sum += sdata[k];
    resbuf[blockIdx.y * gridDim.x + blockIdx.x] = sum;
  }
}

} // extern "C"
