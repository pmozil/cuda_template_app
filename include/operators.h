#pragma once

#ifndef OPERATORS_H
#define OPERATORS_H

extern "C" {
__global__ void explicit_step(const double *T_old, double *T_new, int nz,
                                     int nx, double sx, double sz, double Ttop,
                                     double Tbot);

__global__ void dirichlet_bounds(double *T, int nz, int nx,
                                              double Ttop, double Tbot);

__global__ void jacobi_iteration(const double *rhs,
                                        const double *T_old_guess,
                                        double *T_new_guess, int nz, int nx,
                                        double sx, double sz, double diag);

__global__ void residual(const double *T, const double *rhs,
                                double *resbuf, int nz, int nx, double sx,
                                double sz, double diag);
} // extern "C"

#endif
