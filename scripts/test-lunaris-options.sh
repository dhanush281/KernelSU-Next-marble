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

# Regression: git ls-remote output must never become an executable shell word.
sha=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
[[ "$(printf '%s\trefs/tags/v3.4.2\n' "$sha" | bash scripts/resolve-manager-tag.sh "$sha")" == v3.4.2 ]]
[[ "$(printf '%s\trefs/tags/v3.4.2^{}\n' "$sha" | bash scripts/resolve-manager-tag.sh "$sha")" == v3.4.2 ]]
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/flat" "$tmp/nested/variant"
for dir in "$tmp/flat" "$tmp/nested/variant"; do
  printf 'fixture\n' > "$dir/test.zip"
  (cd "$dir" && sha256sum test.zip > test.zip.sha256)
  printf 'zip_name=test.zip\n' > "$dir/zip-name.env"
done
bash scripts/verify-release-assets.sh "$tmp/flat" "$tmp/flat.list"
bash scripts/verify-release-assets.sh "$tmp/nested" "$tmp/nested.list"
[[ "$(wc -l < "$tmp/flat.list")" == 1 && "$(wc -l < "$tmp/nested.list")" == 1 ]]
printf 'tampered\n' >> "$tmp/flat/test.zip"
if bash scripts/verify-release-assets.sh "$tmp/flat" "$tmp/bad.list"; then
  echo "::error::Checksum regression test accepted a corrupt ZIP"
  exit 1
fi
echo "Tag and release-artifact regression checks passed."
