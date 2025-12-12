#include <filesystem>
#include <iostream>
#include <opencv2/hdf/hdf5.hpp>

#include "config.h"

void saveToH5(std::filesystem::path const &img_path,
              SimulationConfig const &conf,
              std::vector<std::vector<double>> const &images)
{
    if (std::filesystem::exists(img_path))
    {
        std::cout << img_path << " exists, deleting...\n";
        std::filesystem::remove(img_path);
    }

    cv::Ptr<cv::hdf::HDF5> h5io = cv::hdf::open(img_path.string());

    const int height = conf.nz;
    const int width  = conf.nx;
    const size_t expected_size = static_cast<size_t>(height) * width;

    for (int i = 0; i < images.size(); i++)
    {
        const std::vector<double>& flat = images[i];

        if (flat.size() != expected_size)
        {
            std::cerr << "Error: image[" << i << "] has size "
                      << flat.size() << " but expected "
                      << expected_size << " (" << height << "x" << width << ")\n";
            continue;
        }

        cv::Mat img(height, width, CV_64F, const_cast<double*>(flat.data()));

        float img_time_step = float(i) * conf.dt;
        std::string ds_name = "t_" + std::to_string(i);

        h5io->dswrite(img, ds_name);
    }

    h5io->close();
}
