# Open3D for Android arm64-v8a — Usage Guide

This guide explains how to build, install, and use the Open3D C++ library for
Android `arm64-v8a` (API 26+).

---

## 1. Prerequisites

| Tool | Version used | Notes |
|---|---|---|
| Android NDK | r30 beta 1 (`30.0.14904198`) | Set `ANDROID_NDK_HOME` or install via Android SDK Manager. A stable NDK release is recommended for production. |
| CMake | 4.2.3 (host) | Must be ≥ 3.24. The SDK-bundled CMake 3.22.1 is too old for this checkout. |
| Ninja | 1.10.2 | Any recent version works. |
| C++ compiler | NDK Clang 21.0.0 | Provided by the NDK toolchain. |

Set environment variables:

```bash
export ANDROID_NDK_HOME=/path/to/Android/sdk/ndk/30.0.14904198
# Optional: if Ninja is not on PATH, the build script will find it in the SDK.
```

---

## 2. Build and install

### Quick way (recommended)

```bash
cd /path/to/Open3D-andoid
bash scripts/build_android_arm64.sh
```

The script auto-discovers the NDK and Ninja, configures CMake, builds
`libOpen3D.so`, and installs everything into `open3d-android-arm64/`.

### Manual way

```bash
export ANDROID_NDK_HOME=/path/to/Android/sdk/ndk/30.0.14904198

cmake -S . -B build-android-arm64 \
    -G Ninja \
    -DCMAKE_MAKE_PROGRAM=/path/to/ninja \
    -DCMAKE_TOOLCHAIN_FILE=${ANDROID_NDK_HOME}/build/cmake/android.toolchain.cmake \
    -DANDROID_ABI=arm64-v8a \
    -DANDROID_PLATFORM=android-26 \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=open3d-android-arm64 \
    -DBUILD_SHARED_LIBS=ON \
    -DBUILD_PYTHON_MODULE=OFF \
    -DBUILD_GUI=OFF \
    -DBUILD_VISUALIZATION=OFF \
    -DBUILD_TOOLS=OFF \
    -DBUILD_APPS=OFF \
    -DBUILD_UVATLAS=OFF \
    -DBUILD_DATA=OFF \
    -DBUILD_WEBRTC=OFF \
    -DBUILD_JUPYTER_EXTENSION=OFF \
    -DBUILD_EXAMPLES=OFF \
    -DBUILD_UNIT_TESTS=OFF \
    -DBUILD_BENCHMARKS=OFF \
    -DBUILD_CUDA_MODULE=OFF \
    -DBUILD_ISPC_MODULE=OFF \
    -DBUILD_SYCL_MODULE=OFF \
    -DBUILD_TENSORFLOW_OPS=OFF \
    -DBUILD_PYTORCH_OPS=OFF \
    -DBUNDLE_OPEN3D_ML=OFF \
    -DBUILD_LIBREALSENSE=OFF \
    -DBUILD_AZURE_KINECT=OFF \
    -DBUILD_FILAMENT_FROM_SOURCE=OFF \
    -DENABLE_HEADLESS_RENDERING=OFF \
    -DWITH_OPENMP=OFF \
    -DWITH_IPP=OFF \
    -DWITH_MINIZIP=OFF \
    -DUSE_BLAS=ON

cmake --build build-android-arm64 --target Open3D --parallel 10
cmake --install build-android-arm64
```

### Clean rebuild

```bash
rm -rf build-android-arm64 open3d-android-arm64
bash scripts/build_android_arm64.sh
```

---

## 3. Installed artifacts

After installation, `open3d-android-arm64/` contains:

```
open3d-android-arm64/
├── include/
│   └── open3d/              # 806 headers
│       ├── Open3D.h          # Umbrella header
│       ├── geometry/         # PointCloud, TriangleMesh, KDTree, ...
│       ├── io/               # ReadPointCloud, WriteTriangleMesh, ...
│       ├── core/             # Tensor, Device, Dtype (CPU only)
│       ├── t/                # Tensor-based geometry & pipelines (CPU only)
│       ├── pipelines/        # Registration, odometry
│       ├── utility/          # Logging, FileSystem, Timer, ...
│       ├── camera/            # PinholeCameraParameters
│       └── 3rdparty/         # Bundled 3rd-party headers
├── lib/
│   ├── libOpen3D.so          # 57 MB, AArch64 ELF shared library
│   ├── libtbb.so             # TBB runtime (must be shipped alongside)
│   ├── cmake/Open3D/          # CMake package config files
│   └── pkgconfig/Open3D.pc    # pkg-config file
```

---

## 4. Available functionality

### Geometry (legacy Eigen-based API)

| Feature | Header | Notes |
|---|---|---|
| PointCloud | `open3d/geometry/PointCloud.h` | |
| TriangleMesh | `open3d/geometry/TriangleMesh.h` | |
| KDTree / nearest neighbor | `open3d/geometry/KDTreeFlann.h` | Uses nanoflann |
| EstimateNormals | `open3d/geometry/PointCloud.h` | |
| OrientNormals\* | `open3d/geometry/PointCloud.h` | Three variants |
| Ball Pivoting | `open3d/geometry/TriangleMesh.h` | `CreateFromPointCloudBallPivoting` |
| Poisson Reconstruction | `open3d/geometry/TriangleMesh.h` | `CreateFromPointCloudPoisson` |
| Alpha Shapes | `open3d/geometry/TriangleMesh.h` | `CreateFromPointCloudAlphaShape` (uses VTK for normals) |
| VoxelGrid | `open3d/geometry/VoxelGrid.h` | |
| Octree | `open3d/geometry/Octree.h` | |
| LineSet | `open3d/geometry/LineSet.h` | |
| RGBDImage | `open3d/geometry/RGBDImage.h` | |

### I/O

| Format | Read | Write | Notes |
|---|---|---|---|
| PLY | ✅ | ✅ | Native (rply) |
| PCD | ✅ | ✅ | Native |
| PTS | ✅ | ✅ | Native |
| NPZ | ✅ | ✅ | Native |
| OBJ | ✅ (via Assimp) | ✅ (native) | Assimp adds binary size |
| GLTF | ✅ | ✅ | Via tinygltf |
| STL | ✅ | ✅ | |
| JPG / PNG | ✅ | ✅ | Via libjpeg-turbo / libpng |

### Tensor-based API (CPU only)

| Feature | Header |
|---|---|
| Tensor | `open3d/core/Tensor.h` |
| t::geometry::PointCloud | `open3d/t/geometry/PointCloud.h` |
| t::geometry::TriangleMesh | `open3d/t/geometry/TriangleMesh.h` |
| t::geometry::VoxelBlockGrid | `open3d/t/geometry/VoxelBlockGrid.h` |
| NearestNeighborSearch | `open3d/core/nns/NearestNeighborSearch.h` |
| t::pipelines::registration | `open3d/t/pipelines/registration/Registration.h` |

> **Note:** CUDA, SYCL, and ISPC backends are disabled. All tensor operations
> run on CPU only.

### What is NOT included

- Visualization / rendering / GUI (OpenGL, GLFW, Filament)
- WebRTC streaming
- Python bindings
- Azure Kinect / RealSense sensor support
- UVAtlas (UV unwrapping)
- Data download utilities (curl)
- Examples, tools, tests, benchmarks

---

## 5. Using Open3D in your Android project

### Option A: CMake (find_package)

Copy or symlink `open3d-android-arm64/` into your project, then in your
`CMakeLists.txt`:

```cmake
cmake_minimum_required(VERSION 3.24)
project(my_app CXX)

set(CMAKE_CXX_STANDARD 17)

# Point to the installed Open3D
set(Open3D_DIR "/path/to/open3d-android-arm64/lib/cmake/Open3D")

find_package(Open3D REQUIRED)

add_executable(my_app src/main.cpp)
target_link_libraries(my_app PRIVATE Open3D::Open3D)
```

Build with the NDK toolchain:

```bash
cmake -S . -B build \
    -DCMAKE_TOOLCHAIN_FILE=${ANDROID_NDK_HOME}/build/cmake/android.toolchain.cmake \
    -DANDROID_ABI=arm64-v8a \
    -DANDROID_PLATFORM=android-26 \
    -DCMAKE_BUILD_TYPE=Release
cmake --build build
```

### Option B: pkg-config

```bash
export PKG_CONFIG_PATH=/path/to/open3d-android-arm64/lib/pkgconfig
${ANDROID_NDK_HOME}/toolchains/llvm/prebuilt/darwin-x86_64/bin/aarch64-linux-android26-clang++ \
    -std=c++17 main.cpp \
    $(pkg-config --cflags --libs Open3D) \
    -o my_app
```

### Option C: Manual flags

```bash
OPEN3D_DIR=/path/to/open3d-android-arm64

${ANDROID_NDK_HOME}/toolchains/llvm/prebuilt/darwin-x86_64/bin/aarch64-linux-android26-clang++ \
    -std=c++17 \
    -I${OPEN3D_DIR}/include \
    -I${OPEN3D_DIR}/include/open3d/3rdparty \
    -D_GLIBCXX_USE_CXX11_ABI=1 \
    -DFMT_HEADER_ONLY \
    -DFMT_STRING_ALIAS=1 \
    main.cpp \
    -L${OPEN3D_DIR}/lib \
    -lOpen3D -ltbb \
    -o my_app
```

---

## 6. Packaging for an APK / AAR

You must bundle two shared libraries in your `jniLibs/arm64-v8a/` directory:

```
jniLibs/arm64-v8a/
├── libOpen3D.so
└── libtbb.so
```

Both files are in `open3d-android-arm64/lib/`.

If using Gradle (AGP), place them in
`app/src/main/jniLibs/arm64-v8a/` and the build system will package them
automatically.

If using `CMakeLists.txt` with AGP, add:

```cmake
# In your app's CMakeLists.txt (AGP externalNativeBuild)
add_library(Open3D SHARED IMPORTED)
set_target_properties(Open3D PROPERTIES
    IMPORTED_LOCATION ${OPEN3D_DIR}/lib/libOpen3D.so
    INTERFACE_INCLUDE_DIRECTORIES ${OPEN3D_DIR}/include
)

add_library(tbb SHARED IMPORTED)
set_target_properties(tbb PROPERTIES
    IMPORTED_LOCATION ${OPEN3D_DIR}/lib/libtbb.so
)

target_link_libraries(my_app PRIVATE Open3D tbb)
```

---

## 7. Minimal code example

```cpp
#include "open3d/Open3D.h"
#include <iostream>

int main() {
    // Create a point cloud
    auto pcd = std::make_shared<open3d::geometry::PointCloud>();
    pcd->points_.push_back(Eigen::Vector3d(0, 0, 0));
    pcd->points_.push_back(Eigen::Vector3d(1, 0, 0));
    pcd->points_.push_back(Eigen::Vector3d(0, 1, 0));
    pcd->points_.push_back(Eigen::Vector3d(1, 1, 0));

    // Estimate normals
    open3d::geometry::KDTreeSearchParamHybrid param(0.5, true);
    pcd->EstimateNormals(param);

    // Poisson surface reconstruction
    auto [mesh, densities] =
        open3d::geometry::TriangleMesh::CreateFromPointCloudPoisson(*pcd);

    // Write results
    open3d::io::WritePointCloud("output.ply", *pcd);
    open3d::io::WriteTriangleMesh("mesh.ply", *mesh);

    std::cout << "Points: " << pcd->points_.size() << "\n";
    std::cout << "Triangles: " << mesh->triangles_.size() << "\n";

    return 0;
}
```

Compile:

```bash
NDK=${ANDROID_NDK_HOME}/toolchains/llvm/prebuilt/darwin-x86_64/bin
${NDK}/aarch64-linux-android26-clang++ -std=c++17 \
    -I/path/to/open3d-android-arm64/include \
    -I/path/to/open3d-android-arm64/include/open3d/3rdparty \
    -D_GLIBCXX_USE_CXX11_ABI=1 -DFMT_HEADER_ONLY -DFMT_STRING_ALIAS=1 \
    main.cpp \
    -L/path/to/open3d-android-arm64/lib -lOpen3D -ltbb \
    -o my_app
```

---

## 8. Runtime requirements

At runtime, `libOpen3D.so` depends on:

| Library | Source | Must ship? |
|---|---|---|
| `libtbb.so` | Bundled in `open3d-android-arm64/lib/` | **Yes** |
| `liblog.so` | Android platform | No (system library) |
| `libdl.so` | Android platform | No (system library) |
| `libm.so` | Android platform | No (system library) |
| `libc.so` | Android platform | No (system library) |

Minimum Android API level: **26** (set at configure time via
`-DANDROID_PLATFORM=android-26`).

---

## 9. Verifying the build

Check that the library is a valid AArch64 ELF:

```bash
file open3d-android-arm64/lib/libOpen3D.so
# Expected: ELF 64-bit LSB shared object, ARM aarch64

llvm-readelf -d open3d-android-arm64/lib/libOpen3D.so | grep NEEDED
# Expected: libtbb.so, liblog.so, libdl.so, libm.so, libc.so
```

Verify exported symbols:

```bash
llvm-nm -D open3d-android-arm64/lib/libOpen3D.so | grep "CreateFromPointCloud"
# Should show Poisson, BallPivoting, AlphaShape
```

---

## 10. Known limitations

- **NDK r30 beta 1** is not a stable release. Validate with a stable NDK
  before production.
- **VTK** is included for Alpha Shapes normal computation and adds binary
  size. A future optimization could replace this with a lighter Eigen-based
  implementation.
- **Assimp** is included for OBJ read support. Native PLY I/O is lighter.
- **Debug visualization** calls in the SLAC optimizer are compiled out
  (no-ops) when `BUILD_VISUALIZATION=OFF`. This only affects debug output,
  not functionality.
- **No GPU acceleration**: CUDA, SYCL, and ISPC are disabled. All tensor
  operations run on CPU only.