#!/usr/bin/env bash
set -euo pipefail
root="${1:-release-assets}"
output="${2:-release-assets.txt}"
[[ -d "$root" ]] || { echo "::error::Artifact directory missing: $root"; exit 1; }
# download-artifact can extract a single artifact directly into root.
mapfile -d '' -t metadata < <(find "$root" -type f -name zip-name.env -print0 | sort -z)
(( ${#metadata[@]} > 0 )) || { echo "::error::No zip-name.env found in $root"; exit 1; }
assets=()
declare -A seen=()
for envfile in "${metadata[@]}"; do
  dir="$(dirname "$envfile")"
  zip_name="$(sed -n 's/^zip_name=//p' "$envfile")"
  [[ "$zip_name" =~ ^[A-Za-z0-9._-]+\.zip$ ]] || { echo "::error::Invalid ZIP filename in $envfile"; exit 1; }
  [[ -z "${seen[$zip_name]:-}" ]] || { echo "::error::Duplicate release ZIP name: $zip_name"; exit 1; }
  seen[$zip_name]=1
  zip_path="$dir/$zip_name"
  [[ -s "$zip_path" && -s "$zip_path.sha256" ]] || { echo "::error::Missing ZIP or checksum: $zip_path"; exit 1; }
  expected="$(awk 'NR==1 {print $1}' "$zip_path.sha256")"
  [[ "$expected" =~ ^[a-fA-F0-9]{64}$ ]] || { echo "::error::Invalid SHA256 for $zip_path"; exit 1; }
  actual="$(sha256sum "$zip_path" | awk '{print $1}')"
  [[ "$actual" == "$expected" ]] || { echo "::error::Checksum mismatch: $zip_path"; exit 1; }
  assets+=("$zip_path")
done
printf '%s\n' "${assets[@]}" > "$output"
echo "Verified ${#assets[@]} ZIP(s)."
