#!/usr/bin/env bash
set -euo pipefail
sha="${1:?Expected commit SHA}"
# Prefer annotated tag targets; print only the tag field, never the full line.
awk -v sha="$sha" '
  $1 == sha && $2 ~ /^refs\/tags\// {
    tag = $2
    sub(/^refs\/tags\//, "", tag)
    if (tag ~ /\^\{\}$/) {
      sub(/\^\{\}$/, "", tag)
      print tag
      found = 1
      exit
    }
    if (lightweight == "") lightweight = tag
  }
  END { if (!found && lightweight != "") print lightweight }
'
