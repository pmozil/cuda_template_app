#include <filesystem>
#include <vector>

#include "config.h"

void saveToH5(std::filesystem::path const &img_path,
              SimulationConfig const &conf,
              std::vector<std::vector<double>> const &images);
