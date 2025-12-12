#pragma once

#ifndef CONFIG_H
#define CONFIG_H

#include <string>

struct SimulationConfig {
  double L = 150e3;
  double H = 100e3;
  double Tbot = 1300.0;
  double Ttop = 0.0;
  double Tplume = 1500.0;
  double kappa = 1e-6;
  double Wplume = 25e3;

  int nx = 101;
  int nz = 51;
  int nt = 500;

  int max_jacobi_iters = 2000;
  double jacobi_tol = 1e-8;
  int residual_check_freq = 64;

  int block_x = 16;
  int block_y = 8;

  std::string output = "temps.csv";
  std::string output_hdf5 = "temps.hdf5";
  bool write_csv = true;
  bool write_hdf5 = true;
  int save_interval = 10;

  double dx = 0.0;
  double dz = 0.0;
  double dt = 0.0;
  double sx = 0.0;
  double sz = 0.0;
  double diag = 0.0;

  void compute_derived();

  void print() const;

  [[nodiscard]] bool validate() const;
};

#endif // CONFIG_H
