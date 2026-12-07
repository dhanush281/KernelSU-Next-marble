#!/usr/bin/env bash
set -euo pipefail
for script in scripts/*.sh config/anykernel-lunaris.sh; do bash -n "$script"; done
run_matrix() {
  env BUILD_ALL="$1" BUILD_KERNELSU="$2" BUILD_KERNELSU_NEXT="$3" ENABLE_SUSFS="$4" ALL_SOURCES=false KERNEL_SOURCE_INPUT=lunaris-5.10.276 SOURCE_REF_INPUT= GITHUB_OUTPUT= bash scripts/generate-build-matrix.sh
}
run_matrix true false false true | jq -e '.include | length == 3 and ([.[] | select(.manager=="kernelsu" and .enable_susfs=="false")] | length == 1) and ([.[] | select(.manager=="kernelsu-next" and .enable_susfs=="true")] | length == 1) and ([.[] | select(.manager=="kernelsu-next" and .enable_susfs=="false")] | length == 1)' >/dev/null
run_matrix true false false false | jq -e '.include | length == 2 and all(.[]; .enable_susfs=="false")' >/dev/null
run_matrix false true false true | jq -e '.include | length == 1 and .[0].manager=="kernelsu" and .[0].enable_susfs=="false"' >/dev/null
run_matrix false false true true | jq -e '.include | length == 1 and .[0].enable_susfs=="true"' >/dev/null
for lto in full thin none; do
  for scope in image-only full; do
    for manager in kernelsu kernelsu-next; do
      env KERNEL_SOURCE=lunaris-5.10.276 SOURCE_REPO=dhanush281/android_kernel_xiaomi_sm8450 SOURCE_REF=5.10.276 MANAGER="$manager" ENABLE_SUSFS=false BUILD_SCOPE="$scope" LTO="$lto" bash scripts/validate-inputs.sh
    done
    env KERNEL_SOURCE=lunaris-5.10.276 SOURCE_REPO=dhanush281/android_kernel_xiaomi_sm8450 SOURCE_REF=5.10.276 MANAGER=kernelsu-next ENABLE_SUSFS=true BUILD_SCOPE="$scope" LTO="$lto" bash scripts/validate-inputs.sh
  done
done
echo "Lunaris option validation passed."
