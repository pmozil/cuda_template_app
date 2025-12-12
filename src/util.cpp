#include <cstdio>

void write_csv(const char *fname, const double *hT, int nz, int nx) {
  FILE *f = fopen(fname, "w");
  if (!f) {
    perror("fopen");
    return;
  }
  for (int i = 0; i < nz; ++i) {
    for (int j = 0; j < nx; ++j) {
      fprintf(f, "%.12e", hT[i * nx + j]);
      if (j + 1 < nx)
        fputc(',', f);
    }
    fputc('\n', f);
  }
  fclose(f);
}
