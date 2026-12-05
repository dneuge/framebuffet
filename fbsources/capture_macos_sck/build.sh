#!/bin/bash

set -Eeuo pipefail

script_path=$(readlink -f "$0")
script_dir=$(dirname "${script_path}")
root_dir="${script_dir}/../.."
cd "${script_dir}"

src_dir="${script_dir}/src"
build_dir="${script_dir}/build"
release_dir="${script_dir}/release"

function die {
    echo $@
    exit 1
}

"${root_dir}/maintain-build-info.sh" $@ >/dev/null || die "Failed to maintain build info"

source "${root_dir}/_build_target.sh" || die "Failed to include build target script"

if [[ "${BUILD_TARGET}" != "macos" ]]; then
    echo "This module is only relevant for macOS targets; skipping build"
    exit 0
fi

num_jobs=$(( $NUM_CPUS + 1 ))

[[ -d "${build_dir}" ]] && rm -Rf "${build_dir}"
mkdir -p "${build_dir}"

[[ -d "${release_dir}" ]] && rm -Rf "${release_dir}"
mkdir -p "${release_dir}"

## BUILD
cd "${build_dir}"

cmake .. || die "CMake failed"
make -j$num_jobs || die "make failed"

## COPY
mkdir -p "${release_dir}" || die "Failed to create release directory lib"
cp -a fbsource_capture_macos_sck*.${BUILD_TARGET_DYNLIB_EXT}* "${release_dir}/" || die "Failed to copy modules to release directory"
cp -a fbsource_capture_macos_sck.a "${release_dir}/" || die "Failed to copy static library to release directory"

echo Build complete.
