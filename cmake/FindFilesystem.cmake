# Fake FindFilesystem.cmake to satisfy HDF5/H5PP
# (CMake never shipped this module — H5PP incorrectly expects it)
set(Filesystem_FOUND TRUE)

# Provide a dummy Filesystem::Filesystem target
add_library(Filesystem INTERFACE)

# GCC needs stdc++fs for C++17 filesystem
target_link_libraries(Filesystem INTERFACE stdc++fs)

