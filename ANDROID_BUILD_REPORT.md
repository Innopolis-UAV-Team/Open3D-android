# Open3D Android arm64-v8a build report

Status: **build and install succeed.** `libOpen3D.so` (57 MB, AArch64 ELF)
and 806 headers are installed in `open3d-android-arm64/`.

## Source and toolchain

- Open3D commit: `fe3af4bb1f35bf70769311979550da167587dba2`
- Open3D version: 0.19.0+fe3af4bb
- Android ABI: `arm64-v8a`
- Android platform: `android-26`
- NDK: `30.0.14904198-beta1` (Android NDK r30 beta 1)
- NDK path: `/Users/devitt/Library/Android/sdk/ndk/30.0.14904198`
- CMake: 4.2.3 (`/opt/homebrew/bin/cmake`)
- Ninja: 1.10.2 (`/Users/devitt/Library/Android/sdk/cmake/3.22.1/bin/ninja`)

## Current conclusion

The current checkout had no CMake options for fully disabling legacy
visualization/rendering, tools, apps, docs, or VTK. Focused build gates and
Android ExternalProject forwarding were added. The build now completes
successfully, producing a 57 MB `libOpen3D.so` for `arm64-v8a`.

## Configure command

The authoritative repeatable command is implemented in
`scripts/build_android_arm64.sh`.

## Build results

**Complete.** All third-party dependencies (OpenBLAS, VTK, Embree, Assimp,
TBB, ZeroMQ, zlib, PNG, JPEG, fmt, Qhull, PoissonRecon, and others) built
successfully for `arm64-v8a`. `libOpen3D.so` compiled and linked
successfully. Three additional Android-specific issues were found and fixed
(see items 10–12 below).

## Configure errors and adjustments

1. The sandboxed configure could not resolve `github.com` while downloading
   Qhull. Repeating the identical command with approved network access resolved
   this environmental failure.
2. The network-enabled configure failed looking for host `libgfortran.a`.
   Build metadata showed an Android/aarch64 target together with the erroneous
   `CMAKE_OSX_DEPLOYMENT_TARGET=11.0`. Host architecture detection ran before
   `project()` and set `APPLE_AARCH64` during Android cross-compilation. The
   host detection is now skipped when `ANDROID_ABI` is explicitly set.
3. Generation then failed because legacy visualization/OpenGL, tools, and
   `OfflineReconstruction` remained enabled. Explicit build gates were added
   and disabled for Android.
4. A second unconditional `OpenGL::EGL` probe belonged to the GUI Gaussian
   splatting backend. It is now gated by `BUILD_GUI`.
5. The first build found a malformed OpenBLAS byproduct (`libzmq.a` instead of
   `libopenblas.a`) and confirmed that nested ExternalProject configurations
   did not inherit the Android toolchain. The byproduct, ARMV8 target, and
   common Android toolchain forwarding were corrected before retrying the
   dependency in isolation.
6. The isolated OpenBLAS configure then failed because the SDK Ninja executable
   was not visible to the nested CMake process. `CMAKE_MAKE_PROGRAM` is now
   forwarded with the other common ExternalProject settings.
7. The full build then failed in UVAtlas, a tensor-only UV unwrapping feature
   that requires staged DirectX-Headers and DirectXMath packages. UVAtlas is
   outside the locked Android geometry scope, so it now has an explicit build
   gate and is disabled without removing the public API; calling it reports a
   clear runtime error.
8. Compilation exposed an unused `GLHelper.h` include in the renderer-neutral
   `MaterialRecord` data structure. It unnecessarily required GLEW in mesh and
   model I/O consumers; the unused include was removed.
9. Android compilation then found that host `pkg-config` had selected macOS
   curl for `utility/Download.cpp`. Downloadable sample datasets are outside
   scope, so `BUILD_DATA=OFF` now removes the data target, download source, and
   curl/TLS dependency instead of cross-linking a host package.

## Installed artifacts

- `open3d-android-arm64/lib/libOpen3D.so` — 57 MB, ELF 64-bit ARM aarch64
- `open3d-android-arm64/lib/libtbb.so` — TBB runtime
- `open3d-android-arm64/include/open3d/` — 806 headers
- `open3d-android-arm64/lib/cmake/Open3D/` — CMake package config
- `open3d-android-arm64/lib/pkgconfig/Open3D.pc` — pkg-config file

### Dynamic dependencies (llvm-readelf -d)

| Library | Source |
|---|---|
| `libtbb.so` | Bundled TBB runtime |
| `liblog.so` | Android platform (for Assimp/tinyusdz) |
| `libdl.so` | Android platform |
| `libm.so` | Android platform |
| `libc.so` | Android platform |

### Exported symbols verified (llvm-nm -D)

All requested algorithms are present in `libOpen3D.so`:

- `open3d::geometry::KDTreeFlann` — KDTree / nearest neighbor
- `open3d::geometry::PointCloud::EstimateNormals` — normal estimation
- `open3d::geometry::PointCloud::OrientNormals*` — normal orientation
- `open3d::geometry::TriangleMesh::CreateFromPointCloudBallPivoting`
- `open3d::geometry::TriangleMesh::CreateFromPointCloudPoisson`
- `open3d::geometry::TriangleMesh::CreateFromPointCloudAlphaShape`
- `open3d::io::ReadPointCloud` / `WritePointCloud` (PLY, PCD, PTS, NPZ, etc.)
- `open3d::io::ReadTriangleMesh` / `WriteTriangleMesh` (PLY, OBJ, NPZ, etc.)
- `open3d::io::ReadTriangleMeshUsingASSIMP` — OBJ read via Assimp
- `open3d::t::geometry::PointCloud` and `open3d::t::geometry::TriangleMesh`
  (Tensor-based API, CPU only)

## Algorithm availability from source inspection

- PointCloud and TriangleMesh: present in legacy geometry.
- KDTree / nearest neighbor: present; uses nanoflann.
- EstimateNormals and OrientNormals: present.
- Ball Pivoting: present; uses KDTree and requires input normals.
- Poisson Reconstruction: present; uses bundled PoissonRecon.
- Alpha Shapes: present; depends on Qhull and currently uses VTK to compute
  output normals.
- PLY read/write: present through native code and rply.
- OBJ write: native implementation present.
- Public OBJ read: dispatched through Assimp in the current source.

Runtime dependencies, binary sizes, exported symbols, errors, fixes, and the
production recommendation are documented above and below.

## Additional configure/build adjustments (items 10–12)

10. PoissonRecon's `MyMiscellany.h` includes `<sys/timeb.h>` unconditionally,
    but this legacy POSIX header is absent from the Android NDK. It is only
    used under `#ifdef WIN32`, so an empty shim header was added in
    `3rdparty/possionrecon/shim/sys/timeb.h` and included via the PoissonRecon
    CMake target for Android only.

11. PoissonRecon's `MyMiscellany.h` also calls `backtrace()` and
    `backtrace_symbols()` from `<execinfo.h>`, which is also absent from the
    Android NDK. A no-op stub shim was added in
    `3rdparty/possionrecon/shim/execinfo.h`.

12. The link step failed with `undefined symbol: __android_log_print` because
    Assimp (via tinyusdz) references Android logging. `target_link_libraries(
    Open3D PRIVATE log)` was added for Android.

13. The link step also failed with `undefined symbol:
    open3d::visualization::DrawGeometries` because `slac/Visualization.cpp`
    and debug calls in `SLACOptimizer.cpp` and `FillInLinearSystemImpl.h`
    depend on the legacy visualization module. `slac/Visualization.cpp` was
    made conditional on `BUILD_VISUALIZATION` in CMakeLists.txt, and all
    debug visualization calls were wrapped in `#ifdef BUILD_VISUALIZATION`.
    `BUILD_VISUALIZATION` is now defined as a preprocessor macro via
    `open3d_set_global_properties`.

14. `-lstdc++fs` was unconditionally linked on `UNIX AND NOT APPLE`, but
    Android NDK r30 (LLVM 21) does not provide a separate `stdc++fs` library
    (it is built into libc++). The condition was changed to
    `UNIX AND NOT APPLE AND NOT ANDROID`.

## Production recommendation

The build is functional for the requested geometry-only scope on Android
`arm64-v8a` with NDK r30 beta 1. Key caveats:

- **NDK r30 beta 1** is not a stable production baseline. Validate with a
  stable NDK release before production use.
- **VTK** is included for Alpha Shapes normal computation and adds significant
  binary size. A future optimization could replace the VTK normal path with a
  lighter Eigen-based implementation.
- **Assimp** is included for OBJ read support and adds binary size. Native PLY
  I/O is lighter and always available.
- **libtbb.so** must be shipped alongside `libOpen3D.so`.
- Debug visualization calls in SLAC optimizer are no-ops without
  `BUILD_VISUALIZATION`; this only affects debug output, not functionality.
