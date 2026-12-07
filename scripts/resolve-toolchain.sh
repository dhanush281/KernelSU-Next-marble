#!/usr/bin/env bash
set -euo pipefail

# Resolve TOOLCHAIN=auto from kernel preset recommended_toolchain.

if [[ -n "${KERNEL_SOURCE:-}" ]]; then
  SOURCE_REF="${SOURCE_REF:-}"
  bash scripts/resolve-kernel-source.sh >/dev/null
elif [[ -f release/kernel-source.env ]]; then
  # shellcheck disable=SC1091
  source release/kernel-source.env
else
  KERNEL_SOURCE=aosp-pablo
  SOURCE_REF="${SOURCE_REF:-}"
  bash scripts/resolve-kernel-source.sh >/dev/null
fi

if [[ -f release/kernel-source.env ]]; then
  # shellcheck disable=SC1091
  source release/kernel-source.env
fi

TOOLCHAIN="${TOOLCHAIN:-auto}"
if [[ "${TOOLCHAIN}" == "auto" || -z "${TOOLCHAIN}" ]]; then
  TOOLCHAIN="${RECOMMENDED_TOOLCHAIN:-android-r416183b}"
fi

case "${TOOLCHAIN}" in
  android-r416183b|android-r530567|llvm-22.1.8) ;;
  *)
    echo "::error::Unsupported TOOLCHAIN=${TOOLCHAIN}" >&2
    exit 1
    ;;
esac

if [[ "${LTO:-auto}" == "auto" ]]; then
  if [[ "${KERNEL_SOURCE:-}" == "lunaris-5.10.276" ]]; then LTO=full; else LTO=thin; fi
fi
echo "TOOLCHAIN=${TOOLCHAIN}"
echo "LTO=${LTO}"
if [[ -n "${GITHUB_ENV:-}" ]]; then
  printf 'TOOLCHAIN=%s\nLTO=%s\n' "${TOOLCHAIN}" "${LTO}" >> "${GITHUB_ENV}"
fi
