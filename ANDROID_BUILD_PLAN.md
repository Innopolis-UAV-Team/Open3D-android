# Android arm64-v8a standalone build plan

## Locked goal

Produce a repeatable standalone C++ Open3D installation for Android NDK
`arm64-v8a`, API 26, Release, containing `include/` and Android libraries in
`lib/`. No Android application, Gradle, JNI wrapper, or integration work is in
scope.

## Locked requirements

- Use a valid installed Android NDK and the NDK CMake toolchain.
- Use CMake and Ninja only.
- Disable Python, CUDA, SYCL, ISPC, GUI/Filament, WebRTC, ML bindings,
  examples, tests, benchmarks, sensors, and other nonessential features.
- Preserve legacy C++ geometry, PointCloud, TriangleMesh, nearest-neighbor
  search, normals, Ball Pivoting, Poisson, Alpha Shapes, and practical PLY/OBJ
  I/O where their dependencies can cross-compile.
- Keep generated build/install artifacts out of version control.
- Record every configure/build failure and the evidence for each adjustment.

## Locked test method

1. Configure with the NDK toolchain and inspect the CMake summary/cache.
2. Build the smallest relevant target first; after it succeeds, install it.
3. Confirm installed headers and libraries exist.
4. Verify every installed binary is AArch64 Android ELF with NDK LLVM tools.
5. Inspect dynamic dependencies with `llvm-readelf -d` and exported symbols
   with `llvm-nm -D`.
6. Verify requested declarations in installed headers and implementations in
   exported symbols (allowing for C++ symbol mangling).
7. Run the build script from a clean build directory to prove repeatability.

The goal, requirements, and test method above remain locked unless the user
explicitly changes them.

## Research findings

- Open3D commit: `fe3af4bb1f35bf70769311979550da167587dba2`.
- Top-level CMake requires 3.24 or newer.
- Valid NDK found at
  `/Users/devitt/Library/Android/sdk/ndk/30.0.14904198` (r30 beta 1).
- Host CMake is 4.2.3. SDK CMake 3.22.1 is too old for this checkout. SDK Ninja
  1.10.2 is available and can be selected explicitly.
- Existing flags can disable GUI/Filament and WebRTC, but not the legacy
  visualization target, rendering material code, tools, apps, or docs.
- `cpp/open3d/CMakeLists.txt` unconditionally includes legacy visualization;
  `cpp/CMakeLists.txt` unconditionally includes tools and apps.
- Bundled third-party ExternalProject arguments do not currently forward the
  Android toolchain, ABI, platform, or STL settings.
- Alpha Shapes currently calls tensor/VTK normal computation, so VTK is part
  of that algorithm's dependency chain.
- Public OBJ mesh reading dispatches through Assimp; native PLY is lighter.

## Implementation steps and decision log

| Step | Status | Decision / evidence |
|---|---|---|
| Inspect CMake options and target graph | Complete | Flags alone cannot express the requested minimal graph. |
| Map requested algorithms and dependencies | Complete | Algorithms are in the unconditional legacy geometry object target. |
| Inspect local NDK/CMake/Ninja | Complete | Use NDK r30 beta 1, host CMake 4.2.3, SDK Ninja 1.10.2. |
| Review plan and first configure command with user | Complete | User approved the configure/build sequence. |
| Add reproducible build script | Complete | Script validates/discovers NDK and Ninja, then configures/builds/installs. |
| Run configure probe | Complete | Android configure and generation succeed. |
| Apply minimal CMake compatibility changes if required | Complete | Desktop and optional dependency gates added; PoissonRecon shims for `sys/timeb.h` and `execinfo.h`; `-llog` for Android; `BUILD_VISUALIZATION` preprocessor macro; `stdc++fs` excluded for Android; SLAC visualization calls made conditional. |
| Build and install | Complete | `libOpen3D.so` (57 MB, AArch64 ELF) and 806 headers installed. |
| Inspect artifacts and algorithms | Complete | All requested algorithms verified in exported symbols via `llvm-nm -D`. Dynamic deps: libtbb, liblog, libdl, libm, libc. |
| Complete report | Complete | Failures, dependencies, sizes, and production assessment documented. |

### Configure attempt 1

- Sandbox run reached Qhull download and failed because external DNS was
  blocked. No source change was appropriate; the same command was repeated
  with approved network access.
- Network-enabled run failed while finding host `libgfortran.a`.
- Root cause: host `APPLE`/`uname -m` detection runs before `project()`, marking
  an Android target as `APPLE_AARCH64` and setting a macOS deployment target.
- Decision: exclude explicit Android toolchain configurations from the host
  architecture heuristic, then repeat the same configure probe.

### Configure attempts 2-3

- After correcting target detection, generation failed because legacy
  visualization, tools, apps, and the global OpenGL dependency were still in
  the graph despite `BUILD_GUI=OFF`.
- Added explicit `BUILD_VISUALIZATION`, `BUILD_TOOLS`, and `BUILD_APPS` gates;
  the non-rendering material serialization implementation remains with I/O.
- The next generation reached a separate unconditional `OpenGL::EGL` link for
  the GUI Gaussian splatting backend. Decision: gate that backend probe with
  `BUILD_GUI`.

### First build attempt

- Ninja stopped before compilation because `ext_openblas` declared
  `openblas/lib/libzmq.a` as its byproduct while Open3D links
  `openblas/lib/libopenblas.a`.
- The generated nested configure command also used desktop `NEHALEM` and did
  not forward the Android toolchain, ABI, or platform.
- Decision: make the OpenBLAS byproduct explicit, select ARMV8 for
  `arm64-v8a`, and forward Android settings through the common ExternalProject
  arguments before testing `ext_openblas` in isolation.

### Current build checkpoint

- Android OpenBLAS (with f2c LAPACK), VTK, Embree, Assimp, TBB, ZeroMQ, zlib,
  PNG, JPEG, fmt, Qhull, and several header dependencies built successfully.
- Open3D source compilation exposed and fixed unnecessary GLEW and host-curl
  dependencies. The current configure succeeds with OpenGL/GLEW/GLFW/curl off.
- The immediate retry was rejected by the execution environment's temporary
  approval usage limit. No workaround was attempted. Resume the same Open3D
  target build after approval becomes available.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| NDK r30 beta 1 is not a stable production baseline | Prove feasibility with it, explicitly flag the risk, and recommend validation with a stable NDK. |
| Unconditional desktop visualization/OpenGL/GLFW | Introduce the smallest explicit CMake gate only after configure evidence confirms the failure. |
| Third-party projects configure for the host | Forward the NDK toolchain variables through the common ExternalProject argument list. |
| VTK makes Alpha Shapes large or non-portable | First test current VTK path; if blocked, document a focused non-VTK normal-computation alternative. |
| Assimp makes OBJ support heavy | Keep native PLY; evaluate native OBJ dispatch separately from the core build proof. |
| CMake 4 compatibility problems in old dependencies | Record the failing dependency and use the narrowest policy/configuration adjustment. |
