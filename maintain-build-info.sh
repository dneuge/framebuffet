#!/bin/bash

set -Eeuo pipefail

script_path=$(readlink -f "$0")
script_dir=$(dirname "${script_path}")
root_dir="${script_dir}"
cd "${script_dir}"

meta_dir="${root_dir}/support/meta"
build_info_path="${meta_dir}/_framebuffet_buildinfo.h"

# !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
# callers expect a hash, assignable to FRAMEBUFFET_KEEP_BUILDINFO in case of success,
# hence all log output must go to stderr
# !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!

function log {
  echo $@ >&2
}

function die {
  log $@
  exit 1
}

function hash_buildinfo() {
  sha256sum "${build_info_path}" | cut -d' ' -f1 || die "Failed to read/hash: ${build_info_path}"
}

log "Maintaining build info..."
mkdir -p "${meta_dir}" || die "failed to create directory: ${meta_dir}"
if [[ "${FRAMEBUFFET_KEEP_BUILDINFO:-}" != "" ]]; then
  [[ -e "${build_info_path}" ]] || die "Wanted to keep ${FRAMEBUFFET_KEEP_BUILDINFO} but ${build_info_path} does not exist yet."

  existing_hash="$(hash_buildinfo)"

  [[ "${FRAMEBUFFET_KEEP_BUILDINFO}" == "${existing_hash}" ]] || die "Wanted to keep ${FRAMEBUFFET_KEEP_BUILDINFO} but ${build_info_path} differs: ${existing_hash}"

  log "... keeping: ${existing_hash}"
  echo "${FRAMEBUFFET_KEEP_BUILDINFO}"
  exit 0
fi

log "... updating: ${build_info_path}"

source "${root_dir}/_build_target.sh" >&2 || die "Failed to include build target script"

## GENERATE BUILD INFO FILE
cat >"${build_info_path}" <<EOF
#ifndef FRAMEBUFFET__BUILDINFO_H
#define FRAMEBUFFET__BUILDINFO_H

#define FRAMEBUFFET_VERSION "${FRAMEBUFFET_VERSION:-dev}"
#define FRAMEBUFFET_DISTRO "${FRAMEBUFFET_DISTRO:-}"
#define FRAMEBUFFET_BUILD_ID "${FRAMEBUFFET_BUILD_ID:-}"
#define FRAMEBUFFET_BUILD_REF "${FRAMEBUFFET_BUILD_REF:-}"
#define FRAMEBUFFET_BUILD_TARGET "${BUILD_TARGET} ${BUILD_SYSTEM}"
#define FRAMEBUFFET_BUILD_TIME "$(date -u +'%Y-%m-%dT%H:%M:%SZ')"
#define FRAMEBUFFET_BUILD_COMBINED_INFO FRAMEBUFFET_BUILD_REF " " FRAMEBUFFET_BUILD_TARGET " " FRAMEBUFFET_BUILD_TIME " " FRAMEBUFFET_BUILD_ID
#endif //FRAMEBUFFET__BUILDINFO_H
EOF

log
log "------ BUILD INFO FILE"
cat "${build_info_path}" >&2
log "------ END OF BUILD INFO FILE"

# print new hash so caller can cache it to FRAMEBUFFET_KEEP_BUILDINFO if needed
hash_buildinfo
