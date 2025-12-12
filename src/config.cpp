#include "config.h"
#include <algorithm>
#include <cmath>
#include <iostream>

void SimulationConfig::compute_derived() {
  dx = L / (nx - 1);
  dz = H / (nz - 1);
  dt = 0.25 * std::min(dx, dz) * std::min(dx, dz) / kappa;
  sx = kappa * dt / (dx * dx);
  sz = kappa * dt / (dz * dz);
  diag = 1.0 + 2.0 * sx + 2.0 * sz;
}

void SimulationConfig::print() const {
  std::cout << "=== Simulation Configuration ===" << std::endl;
  std::cout << "Physical parameters:" << std::endl;
  std::cout << "  L         = " << L << " m" << std::endl;
  std::cout << "  H         = " << H << " m" << std::endl;
  std::cout << "  Tbot      = " << Tbot << " K" << std::endl;
  std::cout << "  Ttop      = " << Ttop << " K" << std::endl;
  std::cout << "  Tplume    = " << Tplume << " K" << std::endl;
  std::cout << "  kappa     = " << kappa << " m^2/s" << std::endl;
  std::cout << "  Wplume    = " << Wplume << " m" << std::endl;
  std::cout << std::endl;

  std::cout << "Discretization:" << std::endl;
  std::cout << "  nx        = " << nx << std::endl;
  std::cout << "  nz        = " << nz << std::endl;
  std::cout << "  nt        = " << nt << std::endl;
  std::cout << "  dx        = " << dx << " m" << std::endl;
  std::cout << "  dz        = " << dz << " m" << std::endl;
  std::cout << "  dt        = " << dt << " s" << std::endl;
  std::cout << "  sx        = " << sx << std::endl;
  std::cout << "  sz        = " << sz << std::endl;
  std::cout << "  diag      = " << diag << std::endl;
  std::cout << std::endl;

  std::cout << "Solver parameters:" << std::endl;
  std::cout << "  max_jacobi_iters = " << max_jacobi_iters << std::endl;
  std::cout << "  jacobi_tol       = " << jacobi_tol << std::endl;
  std::cout << "  residual_check   = every " << residual_check_freq
            << " iterations" << std::endl;
  std::cout << std::endl;

  std::cout << "GPU parameters:" << std::endl;
  std::cout << "  block_x   = " << block_x << std::endl;
  std::cout << "  block_y   = " << block_y << std::endl;
  std::cout << std::endl;

  std::cout << "Output:" << std::endl;
  if (write_csv) {
    std::cout << "  CSV = " << output << std::endl;
  }
  if (write_hdf5) {
    std::cout << "  HDF5           = " << output_hdf5 << std::endl;
    std::cout << "  save_interval  = " << save_interval << std::endl;
  }
  std::cout << "================================" << std::endl;
}

bool SimulationConfig::validate() const {
  bool valid = true;

  if (nx <= 1 || nz <= 1) {
    std::cerr << "Error: nx and nz must be > 1" << std::endl;
    valid = false;
  }

  if (nt <= 0) {
    std::cerr << "Error: nt must be > 0" << std::endl;
    valid = false;
  }

  if (L <= 0.0 || H <= 0.0) {
    std::cerr << "Error: L and H must be > 0" << std::endl;
    valid = false;
  }

  if (kappa <= 0.0) {
    std::cerr << "Error: kappa must be > 0" << std::endl;
    valid = false;
  }

  if (max_jacobi_iters <= 0) {
    std::cerr << "Error: max_jacobi_iters must be > 0" << std::endl;
    valid = false;
  }

  if (jacobi_tol <= 0.0) {
    std::cerr << "Error: jacobi_tol must be > 0" << std::endl;
    valid = false;
  }

  if (block_x <= 0 || block_y <= 0) {
    std::cerr << "Error: block_x and block_y must be > 0" << std::endl;
    valid = false;
  }

  return valid;
}
