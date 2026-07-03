#!/usr/bin/env bash

set -euo pipefail

readonly ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly BUILD_DIR="${ROOT_DIR}/build-android-arm64"
readonly INSTALL_DIR="${ROOT_DIR}/open3d-android-arm64"
readonly ANDROID_API="${ANDROID_API:-26}"

find_ndk() {
    if [[ -n "${ANDROID_NDK_HOME:-}" ]] &&
       [[ -f "${ANDROID_NDK_HOME}/build/cmake/android.toolchain.cmake" ]]; then
        printf '%s\n' "${ANDROID_NDK_HOME}"
        return
    fi

    local sdk_root="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-${HOME}/Library/Android/sdk}}"
    local candidate
    local selected=""
    for candidate in "${sdk_root}"/ndk/*; do
        if [[ -f "${candidate}/source.properties" ]] &&
           [[ -f "${candidate}/build/cmake/android.toolchain.cmake" ]]; then
            selected="${candidate}"
        fi
    done
    if [[ -n "${selected}" ]]; then
        printf '%s\n' "${selected}"
        return
    fi

    printf 'No complete Android NDK found. Set ANDROID_NDK_HOME.\n' >&2
    return 1
}

find_ninja() {
    if command -v ninja >/dev/null 2>&1; then
        command -v ninja
        return
    fi

    local sdk_root="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-${HOME}/Library/Android/sdk}}"
    local candidate
    local selected=""
    for candidate in "${sdk_root}"/cmake/*/bin/ninja; do
        if [[ -x "${candidate}" ]]; then
            selected="${candidate}"
        fi
    done
    if [[ -n "${selected}" ]]; then
        printf '%s\n' "${selected}"
        return
    fi

    printf 'Ninja was not found in PATH or the Android SDK.\n' >&2
    return 1
}

readonly NDK_DIR="$(find_ndk)"
readonly NINJA="$(find_ninja)"
readonly CMAKE="${CMAKE:-$(command -v cmake)}"

mkdir -p "${BUILD_DIR}" "${INSTALL_DIR}"

"${CMAKE}" -S "${ROOT_DIR}" -B "${BUILD_DIR}" \
    -G Ninja \
    -DCMAKE_MAKE_PROGRAM="${NINJA}" \
    -DCMAKE_TOOLCHAIN_FILE="${NDK_DIR}/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI=arm64-v8a \
    -DANDROID_PLATFORM="android-${ANDROID_API}" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${INSTALL_DIR}" \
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

if [[ -z "${JOBS:-}" ]]; then
    JOBS="$(sysctl -n hw.ncpu 2>/dev/null || getconf _NPROCESSORS_ONLN)"
fi

"${CMAKE}" --build "${BUILD_DIR}" --target Open3D --parallel "${JOBS}"
"${CMAKE}" --install "${BUILD_DIR}"

printf 'Installed libraries:\n'
find "${INSTALL_DIR}/lib" -maxdepth 1 -type f -print 2>/dev/null | sort
