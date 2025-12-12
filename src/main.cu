#include "cli_parser.h"
#include "common.h"
#include "config.h"
#include "operators.h"
#include "util.h"
#include "image_export.h"

#include <iostream>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>

int main(int argc, char **argv) {
    SimulationConfig config;
    if (!CLIParser::parse(argc, argv, config)) {
        return 1;
    }

    config.compute_derived();
    if (!config.validate()) return 1;
    config.print();

    size_t N = (size_t)config.nx * (size_t)config.nz;
    double *hT_exp = (double *)malloc(N * sizeof(double));
    double *hT_imp = (double *)malloc(N * sizeof(double));

    // ----------------------------------------
    // INITIAL CONDITIONS
    // ----------------------------------------
    for (int i = 0; i < config.nz; ++i) {
        // double zfrac = (double)i / (double)(config.nz - 1);
        // double Tval = (1.0 - zfrac) * config.Tbot + zfrac * config.Ttop;
        double Tval = 0.0f;
        for (int j = 0; j < config.nx; ++j) {
            hT_exp[i * config.nx + j] = Tval;
            hT_imp[i * config.nx + j] = Tval;
        }
    }
    for (int j = 0; j < config.nx; ++j) {
        double x = -config.L / 2.0 + j * config.dx;
        if (fabs(x) <= config.Wplume / 2.0) {
            hT_exp[j] = config.Tplume;
            hT_imp[j] = config.Tplume;
        }
    }

    // ----------------------------------------
    // ALLOCATE DEVICE MEMORY
    // ----------------------------------------
    double *dT_old, *dT_new;
    CUDA_CHECK(cudaMalloc(&dT_old, N * sizeof(double)));
    CUDA_CHECK(cudaMalloc(&dT_new, N * sizeof(double)));

    CUDA_CHECK(cudaMemcpy(dT_old, hT_exp, N * sizeof(double), cudaMemcpyHostToDevice));
    CUDA_CHECK(cudaMemcpy(dT_new, hT_exp, N * sizeof(double), cudaMemcpyHostToDevice));

    dim3 block(config.block_x, config.block_y);
    dim3 grid((config.nx + block.x - 1) / block.x,
              (config.nz + block.y - 1) / block.y);

    // ============================================================
    //   IMAGE STORAGE FOR HDF5 (explicit + implicit)
    // ============================================================
    std::vector<std::vector<double>> explicit_images;
    std::vector<std::vector<double>> implicit_images;

    // ============================================================
    //   EXPLICIT SOLVER
    // ============================================================
    std::cout << "\nStarting explicit solver on GPU...\n";
    auto t0 = std::chrono::high_resolution_clock::now();

    for (int n = 0; n < config.nt; ++n)
    {
        explicit_step<<<grid, block>>>(dT_old, dT_new,
                                       config.nz, config.nx,
                                       config.sx, config.sz,
                                       config.Ttop, config.Tbot);
        CUDA_CHECK(cudaGetLastError());
        std::swap(dT_old, dT_new);

        // Save image every save_interval
        if (config.write_hdf5 && (n % config.save_interval == 0))
        {
            CUDA_CHECK(cudaMemcpy(hT_exp, dT_new, N * sizeof(double),
                                  cudaMemcpyDeviceToHost));
            explicit_images.emplace_back(hT_exp, hT_exp + N);
        }
    }

    CUDA_CHECK(cudaDeviceSynchronize());
    auto t1 = std::chrono::high_resolution_clock::now();
    double elapsed_exp = std::chrono::duration<double>(t1 - t0).count();
    std::cout << "Explicit: elapsed " << elapsed_exp << "s\n";

    CUDA_CHECK(cudaMemcpy(hT_exp, dT_old, N * sizeof(double), cudaMemcpyDeviceToHost));

    if (config.write_csv) {
        write_csv(config.output.c_str(), hT_exp, config.nz, config.nx);
        std::cout << "Wrote " << config.output.c_str() << "\n";
    }

    // ============================================================
    // IMPLICIT SOLVER
    // ============================================================
    double *d_rhs, *dT_guess, *dT_guess_new;
    CUDA_CHECK(cudaMalloc(&d_rhs, N * sizeof(double)));
    CUDA_CHECK(cudaMalloc(&dT_guess, N * sizeof(double)));
    CUDA_CHECK(cudaMalloc(&dT_guess_new, N * sizeof(double)));

    CUDA_CHECK(cudaMemcpy(dT_guess, hT_imp, N * sizeof(double), cudaMemcpyHostToDevice));
    CUDA_CHECK(cudaMemcpy(d_rhs,   hT_imp, N * sizeof(double), cudaMemcpyHostToDevice));

    size_t resbuf_size = grid.x * grid.y;
    double *d_resbuf;
    CUDA_CHECK(cudaMalloc(&d_resbuf, resbuf_size * sizeof(double)));
    double *h_resbuf = (double *)malloc(resbuf_size * sizeof(double));

    std::cout << "\nStarting implicit (Jacobi) solver on GPU...\n";
    t0 = std::chrono::high_resolution_clock::now();

    for (int n = 0; n < config.nt; ++n)
    {
        CUDA_CHECK(cudaMemcpy(d_rhs, dT_guess, N * sizeof(double),
                              cudaMemcpyDeviceToDevice));

        {
            int threads = 256;
            int blocks = (config.nx + threads - 1) / threads;
            dirichlet_bounds<<<blocks, threads>>>(d_rhs, config.nz, config.nx,
                                                  config.Ttop, config.Tbot);
            CUDA_CHECK(cudaGetLastError());
        }

        CUDA_CHECK(cudaMemcpy(dT_guess_new, dT_guess, N * sizeof(double),
                              cudaMemcpyDeviceToDevice));

        for (int iter = 0; iter < config.max_jacobi_iters; ++iter)
        {
            jacobi_iteration<<<grid, block>>>(d_rhs, dT_guess_new, dT_guess,
                                              config.nz, config.nx,
                                              config.sx, config.sz,
                                              config.diag);
            CUDA_CHECK(cudaGetLastError());
            std::swap(dT_guess, dT_guess_new);

            if (iter % config.residual_check_freq == 0)
            {
                residual<<<grid, block>>>(dT_guess, d_rhs, d_resbuf,
                                          config.nz, config.nx,
                                          config.sx, config.sz,
                                          config.diag);
                CUDA_CHECK(cudaGetLastError());

                CUDA_CHECK(cudaMemcpy(h_resbuf, d_resbuf,
                                      resbuf_size * sizeof(double),
                                      cudaMemcpyDeviceToHost));

                double sum = 0.0;
                for (size_t k = 0; k < resbuf_size; ++k)
                    sum += h_resbuf[k];

                double rms = sqrt(sum / (double)N);
                if (rms < config.jacobi_tol) break;
            }
        }

        // Save image
        if (config.write_hdf5 && (n % config.save_interval == 0))
        {
            CUDA_CHECK(cudaMemcpy(hT_imp, dT_guess, N * sizeof(double),
                                  cudaMemcpyDeviceToHost));
            implicit_images.emplace_back(hT_imp, hT_imp + N);
        }
    }

    CUDA_CHECK(cudaDeviceSynchronize());
    t1 = std::chrono::high_resolution_clock::now();
    double elapsed_imp = std::chrono::duration<double>(t1 - t0).count();
    std::cout << "Implicit (Jacobi): elapsed " << elapsed_imp << "s\n";

    CUDA_CHECK(cudaMemcpy(hT_imp, dT_guess, N * sizeof(double), cudaMemcpyDeviceToHost));

    if (config.write_csv) {
        std::string out = "implicit_" + config.output;
        write_csv(out.c_str(), hT_imp, config.nz, config.nx);
        std::cout << "Wrote " << out.c_str() << "\n";
    }

    // ============================================================
    //   HDF5 EXPORT
    // ============================================================
    if (config.write_hdf5 && !config.output_hdf5.empty())
    {
        std::cout << "\nSaving HDF5: " << config.output_hdf5 << "\n";
        saveToH5(config.output_hdf5, config, explicit_images);
        saveToH5("implicit_" + config.output_hdf5, config, implicit_images);
    }

    // Cleanup
    cudaFree(dT_old);
    cudaFree(dT_new);
    cudaFree(d_rhs);
    cudaFree(dT_guess);
    cudaFree(dT_guess_new);
    cudaFree(d_resbuf);
    free(h_resbuf);
    free(hT_exp);
    free(hT_imp);

    std::cout << "\nDone.\n";
    return 0;
}
