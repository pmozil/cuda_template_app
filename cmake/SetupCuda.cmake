function(DetectCuda MINIMUM_VERSION_REQUIRED_MAJOR)
    include(CheckLanguage)
    check_language(CUDA)
    if (NOT ${CMAKE_CUDA_COMPILER} MATCHES "nvcc|clang")
        find_program(CMAKE_CUDA_COMPILER NAMES nvcc PATHS "/usr/local/cuda/bin")
    endif ()

    if (${CMAKE_CUDA_COMPILER} MATCHES "nvcc|clang")
        include(FindCUDAToolkit)
        find_package(CUDAToolkit REQUIRED)
        set(CUDA_INSTALLED CUDAToolkit_FOUND PARENT_SCOPE)
        set(CUDA_VERSION_MAJOR_MINOR "${CUDAToolkit_VERSION_MAJOR}.${CUDAToolkit_VERSION_MINOR}" PARENT_SCOPE)
        if (${CUDAToolkit_VERSION_MAJOR} LESS ${MINIMUM_VERSION_REQUIRED_MAJOR})
            set(CUDA_INSTALLED false PARENT_SCOPE)
        endif ()
    else ()
        set(CUDA_INSTALLED false PARENT_SCOPE)
    endif ()
endfunction()

# Sets the basic variables for CUDA (the compiler, C++ standard etc...)
macro(SetCudaBasicVariables)
    set(CMAKE_CUDA_COMPILER ${CUDAToolkit_NVCC_EXECUTABLE})
    set(CMAKE_CUDA_HOST_COMPILER ${CMAKE_CXX_COMPILER})
    message(STATUS "Setting CUDA compiler to ${CUDAToolkit_NVCC_EXECUTABLE} (C++${CMAKE_CUDA_STANDARD}) with ${CMAKE_CXX_COMPILER} as host compiler.")
    set(CMAKE_CUDA_STANDARD_REQUIRED ON)
    set(CUDA_64_BIT_DEVICE_CODE ON)
    set(CMAKE_CUDA_RUNTIME_LIBRARY "None")
    set(CMAKE_CUDA_ARCHITECTURES)
    set(CUDA_PTX_OUTPUT_DIR "${CMAKE_BINARY_DIR}/lib/ptx")
    enable_language(CUDA)
    # Enable the CUDA-dependent code.
    add_definitions(-DCUDA_INSTALLED=true)
    # Enable NVTX if compiled in a profiler mode.
    if (CMAKE_BUILD_TYPE STREQUAL "RelWithDebInfo")
        message(STATUS "RelWithDebInfo build, setting up NVTX...")
        #pass the definitions from CMake to the preprocessor
        add_definitions(-DUSE_NVTX=1)
    endif ()
endmacro()

macro(DetectAndSetupCUDA MINIMUM_VERSION_REQUIRED_MAJOR)
    DetectCuda(MINIMUM_VERSION_REQUIRED_MAJOR)
    if (CUDA_INSTALLED)
        message(STATUS "CUDA ${CUDA_VERSION_MAJOR_MINOR} present... ")
        SetCudaBasicVariables()
        SetGeneralCompileFlags()
    else ()
        message(STATUS "CUDA not present, or the version is too old.(${CUDA_VERSION_MAJOR_MINOR})")
        return() #stop cmake generation
    endif ()
endmacro()

macro(SetGeneralCompileFlags)
    string(CONCAT FLAGS_GENERAL_CXX
           "-march=native;"
           "-Wall;"
           "-Wextra;"
           "-fexceptions;"
    )
    set(FLAGS_DEBUG_CXX "-g3;-Og;-O0;-fno-elide-constructors;${FLAGS_GENERAL_CXX}")
    set(FLAGS_RELEASE_CXX "-O3;-DNDEBUG;${FLAGS_GENERAL_CXX}")
    set(FLAGS_RELWITHDEBINFO_CXX "-g3;-pg;-O2;${FLAGS_GENERAL_CXX}")

    string(CONCAT FLAGS_GENERAL_CUDA
           "--expt-relaxed-constexpr;"
           "--expt-extended-lambda;"
           "-diag-suppress=20014;"
           "-rdc=true;"
           "--use_fast_math;"
           "--keep-device-functions;"
           "--forward-unknown-to-host-compiler;"
           "--forward-unknown-to-host-linker;"
           "-t=0;"
    )
    if (${CMAKE_CUDA_HOST_COMPILER} MATCHES "g\\+\\+")
        string(CONCAT FLAGS_GENERAL_CUDA
               "-Xcompiler;"
               "-rdynamic "
               "-Wno-psabi "
               "-fno-strict-aliasing;"
        )
    endif ()
    set(FLAGS_DEBUG_CUDA "-G;--keep;-src-in-ptx;${FLAGS_GENERAL_CUDA}")
    set(FLAGS_RELEASE_CUDA "-O3;--extra-device-vectorization;-DNDEBUG;--split-compile=0;${FLAGS_GENERAL_CUDA}")
    set(FLAGS_RELWITHDEBINFO_CUDA "-O2;--extra-device-vectorization;-lineinfo;-DUSE_NVTX;-src-in-ptx;${FLAGS_GENERAL_CUDA}")
    set(CMAKE_CUDA_ARCHITECTURES "${SUPPORTED_CUDA_ARCHS}")
endmacro()

#Set default compile options for a target.
macro(SetTargetCompileOptionsCuda TGT)
    set_property(TARGET ${TGT} PROPERTY CUDA_CXX_STANDARD ${CMAKE_CXX_STANDARD})
    set_property(TARGET ${TGT} PROPERTY CUDA_RESOLVE_DEVICE_SYMBOLS ON)
    set_target_properties(${TGT} PROPERTIES CUDA_ARCHITECTURES "${SUPPORTED_CUDA_ARCHS}")
    set_target_properties(${TGT} PROPERTIES CUDA_SEPARABLE_COMPILATION ON)
    set_target_properties(${TGT} PROPERTIES POSITION_INDEPENDENT_CODE ON)
    target_compile_options(${TGT} PRIVATE "$<$<AND:$<CONFIG:Debug>,$<COMPILE_LANGUAGE:CUDA>>:${FLAGS_DEBUG_CUDA}>")
    target_compile_options(${TGT} PRIVATE "$<$<AND:$<CONFIG:RelWithDebInfo>,$<COMPILE_LANGUAGE:CUDA>>:${FLAGS_RELWITHDEBINFO_CUDA}>")
    target_compile_options(${TGT} PRIVATE "$<$<AND:$<CONFIG:Release>,$<COMPILE_LANGUAGE:CUDA>>:${FLAGS_RELEASE_CUDA}>")
endmacro()

macro(SetTargetCompileOptions TGT)
    message(STATUS "Setting up compiler options for target ${TGT} ...")
    set_property(TARGET ${TGT} PROPERTY CXX_STANDARD ${CMAKE_CXX_STANDARD})
    target_compile_options(${TGT} PRIVATE "$<$<AND:$<CONFIG:Debug>,$<COMPILE_LANGUAGE:CXX>>:${FLAGS_DEBUG_CXX}>")
    target_compile_options(${TGT} PRIVATE "$<$<AND:$<CONFIG:RelWithDebInfo>,$<COMPILE_LANGUAGE:CXX>>:${FLAGS_RELWITHDEBINFO_CXX}>")
    target_compile_options(${TGT} PRIVATE "$<$<AND:$<CONFIG:Release>,$<COMPILE_LANGUAGE:CXX>>:${FLAGS_RELEASE_CXX}>")
    SetTargetCompileOptionsCuda(${TGT})
endmacro()


############## actual setup starts here ###########################################
# stuff for opencv
if (POLICY CMP0146)
    cmake_policy(SET CMP0146 NEW)
endif ()

set(SUPPORTED_CUDA_ARCHS 80-virtual 89-real)
set(CMAKE_CXX_STANDARD 20)

DetectAndSetupCuda(13)
