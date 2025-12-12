#include "cli_parser.h"
#include <cstdlib>
#include <cstring>
#include <iostream>

bool CLIParser::parse(int argc, char **argv, SimulationConfig &config) {
  for (int i = 1; i < argc; ++i) {
    std::string arg = argv[i];

    if (arg == "-h" || arg == "--help") {
      print_usage(argv[0]);
      return false;
    }

    else if (arg == "--L" && i + 1 < argc) {
      if (!parse_double(argv[++i], config.L))
        return false;
    } else if (arg == "--H" && i + 1 < argc) {
      if (!parse_double(argv[++i], config.H))
        return false;
    } else if (arg == "--Tbot" && i + 1 < argc) {
      if (!parse_double(argv[++i], config.Tbot))
        return false;
    } else if (arg == "--Ttop" && i + 1 < argc) {
      if (!parse_double(argv[++i], config.Ttop))
        return false;
    } else if (arg == "--Tplume" && i + 1 < argc) {
      if (!parse_double(argv[++i], config.Tplume))
        return false;
    } else if (arg == "--kappa" && i + 1 < argc) {
      if (!parse_double(argv[++i], config.kappa))
        return false;
    } else if (arg == "--Wplume" && i + 1 < argc) {
      if (!parse_double(argv[++i], config.Wplume))
        return false;
    } else if (arg == "--nx" && i + 1 < argc) {
      if (!parse_int(argv[++i], config.nx))
        return false;
    } else if (arg == "--nz" && i + 1 < argc) {
      if (!parse_int(argv[++i], config.nz))
        return false;
    } else if (arg == "--nt" && i + 1 < argc) {
      if (!parse_int(argv[++i], config.nt))
        return false;
    } else if (arg == "--max-jacobi-iters" && i + 1 < argc) {
      if (!parse_int(argv[++i], config.max_jacobi_iters))
        return false;
    } else if (arg == "--jacobi-tol" && i + 1 < argc) {
      if (!parse_double(argv[++i], config.jacobi_tol))
        return false;
    } else if (arg == "--residual-check-freq" && i + 1 < argc) {
      if (!parse_int(argv[++i], config.residual_check_freq))
        return false;
    } else if (arg == "--block-x" && i + 1 < argc) {
      if (!parse_int(argv[++i], config.block_x))
        return false;
    } else if (arg == "--block-y" && i + 1 < argc) {
      if (!parse_int(argv[++i], config.block_y))
        return false;
    } else if (arg == "--output" && i + 1 < argc) {
      config.output = argv[++i];
    } else if (arg == "--output-hdf5" && i + 1 < argc) {
      config.output_hdf5 = argv[++i];
      config.write_hdf5 = true;
    } else if (arg == "--no-csv") {
      config.write_csv = false;
    } else if (arg == "--save-interval" && i + 1 < argc) {
      if (!parse_int(argv[++i], config.save_interval))
        return false;
    }

    else {
      std::cerr << "Error: Unknown option '" << arg << "'" << std::endl;
      print_usage(argv[0]);
      return false;
    }
  }

  return true;
}

void CLIParser::print_usage(const char *program_name) {
  std::cout << "Usage: " << program_name << " [options]\n\n";
  std::cout << "Physical parameters:\n";
  std::cout << "  --L <value>              Domain length (default: 150e3)\n";
  std::cout << "  --H <value>              Domain height (default: 100e3)\n";
  std::cout
      << "  --Tbot <value>           Bottom temperature (default: 1300.0)\n";
  std::cout << "  --Ttop <value>           Top temperature (default: 0.0)\n";
  std::cout
      << "  --Tplume <value>         Plume temperature (default: 1500.0)\n";
  std::cout
      << "  --kappa <value>          Thermal diffusivity (default: 1e-6)\n";
  std::cout << "  --Wplume <value>         Plume width (default: 25e3)\n\n";

  std::cout << "Discretization:\n";
  std::cout << "  --nx <value>             Grid points in x (default: 201)\n";
  std::cout << "  --nz <value>             Grid points in z (default: 101)\n";
  std::cout
      << "  --nt <value>             Number of time steps (default: 500)\n\n";

  std::cout << "Solver parameters:\n";
  std::cout
      << "  --max-jacobi-iters <N>   Max Jacobi iterations (default: 2000)\n";
  std::cout << "  --jacobi-tol <value>     Jacobi tolerance (default: 1e-8)\n";
  std::cout << "  --residual-check-freq <N> Residual check frequency (default: "
               "64)\n\n";

  std::cout << "GPU parameters:\n";
  std::cout << "  --block-x <value>        Thread block size x (default: 16)\n";
  std::cout
      << "  --block-y <value>        Thread block size y (default: 8)\n\n";

  std::cout << "Output:\n";
  std::cout << "  --output <file> Explicit CSV output (default: "
               "explicit.csv)\n";
  std::cout << "  --output-hdf5 <file>     HDF5 output file (default: temps.hdf5)\n";
  std::cout << "  --no-csv                 Disable CSV output\n";
  std::cout << "  --save-interval <N>      Save every N timesteps for HDF5 "
               "(default: 10)\n\n";

  std::cout << "Other:\n";
  std::cout << "  -h, --help               Show this help message\n";
}

bool CLIParser::parse_double(const char *str, double &value) {
  char *end;
  value = std::strtod(str, &end);
  if (end == str || *end != '\0') {
    std::cerr << "Error: Invalid double value '" << str << "'" << std::endl;
    return false;
  }
  return true;
}

bool CLIParser::parse_int(const char *str, int &value) {
  char *end;
  long val = std::strtol(str, &end, 10);
  if (end == str || *end != '\0') {
    std::cerr << "Error: Invalid integer value '" << str << "'" << std::endl;
    return false;
  }
  value = static_cast<int>(val);
  return true;
}
