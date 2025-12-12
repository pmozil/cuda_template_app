cmake_minimum_required(VERSION 3.15 FATAL_ERROR)

project(heat_exchange LANGUAGES CXX CUDA)

include(${CMAKE_SOURCE_DIR}/cmake/SetupCuda.cmake)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

if (NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release)
endif()

include(${CMAKE_SOURCE_DIR}/cmake/CompilerWarnings.cmake)
set(WARNINGS_AS_ERRORS ON)

# ============================================================
# OpenCV: try system package, otherwise fetch it
# ============================================================

include(FetchContent)

set(OPENCV_VERSION_TAG 4.10.0)

# Try system OpenCV first
find_package(OpenCV REQUIRED COMPONENTS core imgproc highgui hdf)

if (OpenCV_FOUND)
    message(STATUS "Found system OpenCV: ${OpenCV_VERSION}")
else()
    message(WARNING "System OpenCV not found. Fetching OpenCV ${OPENCV_VERSION_TAG}...")

    set(BUILD_LIST "core,imgproc,imgcodecs,highgui" CACHE STRING "" FORCE)
    set(BUILD_opencv_world OFF CACHE BOOL "" FORCE)
    set(BUILD_TESTS OFF CACHE BOOL "" FORCE)
    set(BUILD_PERF_TESTS OFF CACHE BOOL "" FORCE)

    FetchContent_Declare(
        opencv
        GIT_REPOSITORY https://github.com/opencv/opencv.git
        GIT_TAG        ${OPENCV_VERSION_TAG}
    )

    FetchContent_MakeAvailable(opencv)

    set(OpenCV_LIBS opencv_core opencv_imgproc opencv_highgui opencv_hdf)
    set(OpenCV_INCLUDE_DIRS ${opencv_SOURCE_DIR}/include)
endif()

# ============================================================
# Project sources
# ============================================================

file(GLOB HEADERS ${CMAKE_SOURCE_DIR}/include/*.h)

add_library(${PROJECT_NAME}_lib
    ${CMAKE_SOURCE_DIR}/src/util.cpp
    ${CMAKE_SOURCE_DIR}/src/cli_parser.cpp
    ${CMAKE_SOURCE_DIR}/src/config.cpp
    ${CMAKE_SOURCE_DIR}/src/image_export.cpp
    ${HEADERS}
)

target_include_directories(${PROJECT_NAME}_lib PRIVATE
    ${CMAKE_SOURCE_DIR}/include
    ${OpenCV_INCLUDE_DIRS}
)

target_link_libraries(${PROJECT_NAME}_lib PRIVATE
    ${OpenCV_LIBS}
)

set_target_properties(${PROJECT_NAME}_lib PROPERTIES
    CUDA_SEPARABLE_COMPILATION ON
)

# SetTargetCompileOptions(${PROJECT_NAME}_lib)

add_executable(${PROJECT_NAME}
    ${CMAKE_SOURCE_DIR}/src/main.cu
    ${CMAKE_SOURCE_DIR}/src/operators.cu
    ${HEADERS}
)

target_include_directories(${PROJECT_NAME} PRIVATE
    ${CMAKE_SOURCE_DIR}/include
    ${OpenCV_INCLUDE_DIRS}
)

target_link_libraries(${PROJECT_NAME} PUBLIC
    ${PROJECT_NAME}_lib
    ${OpenCV_LIBS}
    CUDA::cudart_static
)

set_target_properties(${PROJECT_NAME} PROPERTIES
    CUDA_SEPARABLE_COMPILATION ON
)

# SetTargetCompileOptions(${PROJECT_NAME})
