#!/usr/bin/env bash
set -euo pipefail

source config/marble.env

MANAGER="${MANAGER:-kernelsu-next}"
MANAGER_REF="${MANAGER_REF:-}"
ENABLE_SUSFS="${ENABLE_SUSFS:-false}"
KERNEL_DIR="${KERNEL_DIR:-kernel-source}"

mkdir -p release

source_commit="$(git -C "${KERNEL_DIR}" rev-parse HEAD)"
manager_repo=""
manager_effective_ref=""
manager_commit=""
manager_tag=""
manager_setup_path=""
susfs_commit=""
susfs_reported_version=""
susfs_url=""

manager_repo="$(jq -r --arg manager "${MANAGER}" '.[$manager].repo' config/managers.json)"
manager_default_ref="$(jq -r --arg manager "${MANAGER}" '.[$manager].ref // empty' config/managers.json)"

if [[ "${ENABLE_SUSFS}" == "true" ]]; then
  susfs_repo_override="$(jq -r --arg manager "${MANAGER}" '.[$manager].susfs.repo // empty' config/managers.json)"
  if [[ -n "${susfs_repo_override}" ]]; then
    manager_repo="${susfs_repo_override}"
  fi
  susfs_ref_override="$(jq -r --arg manager "${MANAGER}" '.[$manager].susfs.ref // empty' config/managers.json)"
  if [[ -n "${susfs_ref_override}" ]]; then
    manager_default_ref="${susfs_ref_override}"
  fi
fi

if [[ "${KERNEL_SOURCE:-}" == "lunaris-5.10.276" ]]; then
  case "${MANAGER}:${ENABLE_SUSFS}" in
    kernelsu:false) manager_default_ref=0c0fdb960178fa12d80d6cbcfdcb6ad8be6a865d ;; # v3.3.1
    kernelsu-next:false) manager_default_ref=4c706b5938665866ebe16944a481a7b91e3396af ;; # v3.4.2
    kernelsu-next:true) manager_default_ref=56ae6ae415f7ccf7e2ef868a6483c92534e9f951 ;; # pershoot/dev-susfs
    *) echo "::error::Unsupported Lunaris manager combination"; exit 1 ;;
  esac
fi

if [[ -z "${manager_default_ref}" ]]; then
  if command -v gh >/dev/null 2>&1; then
    manager_default_ref="$(gh api "repos/${manager_repo}" --jq .default_branch)"
  else
    manager_default_ref="$(git ls-remote --symref "https://github.com/${manager_repo}.git" HEAD 2>/dev/null | awk '/^ref: / { sub("refs/heads/", "", $2); print $2; exit }')"
  fi
  [[ -z "${manager_default_ref}" ]] && manager_default_ref="main"
fi

if [[ "${ENABLE_SUSFS}" == "true" ]]; then
  manager_effective_ref="${manager_default_ref}"
else
  manager_effective_ref="${MANAGER_REF:-${manager_default_ref}}"
fi
manager_setup_path="$(jq -r --arg manager "${MANAGER}" '.[$manager].setup_path' config/managers.json)"

if command -v gh >/dev/null 2>&1; then
  manager_commit="$(gh api "repos/${manager_repo}/commits/${manager_effective_ref}" --jq .sha)"
else
  manager_commit="$(git ls-remote "https://github.com/${manager_repo}.git" \
    "refs/heads/${manager_effective_ref}" "refs/tags/${manager_effective_ref}^{}" "refs/tags/${manager_effective_ref}" |
    awk 'NR == 1 { print $1 }')"
  if [[ -z "${manager_commit}" && "${manager_effective_ref}" =~ ^[0-9a-fA-F]{40}$ ]]; then
    manager_commit="${manager_effective_ref}"
  fi
fi
if [[ -z "${manager_commit}" ]]; then
  echo "::error::Could not resolve manager ref ${manager_repo}@${manager_effective_ref}"
  exit 1
fi

all_tags="$(git ls-remote --tags "https://github.com/${manager_repo}.git" 2>/dev/null || true)"
manager_tag="$(printf '%s\n' "${all_tags}" | bash scripts/resolve-manager-tag.sh "${manager_commit}")"

if [[ "${ENABLE_SUSFS}" == "true" ]]; then
  susfs_commit="${SUSFS_COMMIT}"
  if [[ "${KERNEL_SOURCE:-}" == "lunaris-5.10.276" ]]; then
    # Tested patch layout for the 5.10.276 context adaptation.
    susfs_commit=088fd87d11809bc732c9d3d11f16b05af2c26b85
  fi

  tmp_susfs="$(mktemp -d)"
  cleanup_tmp_susfs() {
    local dir="${1:-}"
    [[ -n "${dir}" && -d "${dir}" ]] || return 0
    chmod -R u+w "${dir}" 2>/dev/null || true
    rm -rf "${dir}" 2>/dev/null || true
  }
  trap 'cleanup_tmp_susfs "${tmp_susfs}"' EXIT

  git clone --filter=blob:none --no-checkout "${SUSFS_REPO}" "${tmp_susfs}"
  git -C "${tmp_susfs}" checkout "${susfs_commit}"
  susfs_commit="$(git -C "${tmp_susfs}" rev-parse HEAD)"
  susfs_reported_version="$(
    find "${tmp_susfs}/kernel_patches" -path '*/include/linux/susfs.h' -type f -print0 2>/dev/null |
      xargs -0 -r grep -hoE 'SUSFS_VERSION[[:space:]]+"v[0-9]+\.[0-9]+\.[0-9]+"' 2>/dev/null |
      head -n1 |
      sed -E 's/.*"(v[^"]+)".*/\1/' || true
  )"

  cleanup_tmp_susfs "${tmp_susfs}"
  trap - EXIT

  susfs_url="https://gitlab.com/simonpunk/susfs4ksu/-/commit/${susfs_commit}"
fi

{
  printf 'source_commit=%q\n' "${source_commit}"
  printf 'manager=%q\n' "${MANAGER}"
  printf 'manager_repo=%q\n' "${manager_repo}"
  printf 'manager_ref=%q\n' "${manager_effective_ref}"
  printf 'manager_commit=%q\n' "${manager_commit}"
  printf 'manager_tag=%q\n' "${manager_tag}"
  printf 'manager_setup_path=%q\n' "${manager_setup_path}"
  printf 'enable_susfs=%q\n' "${ENABLE_SUSFS}"
  printf 'susfs_kernel_branch=%q\n' "${SUSFS_KERNEL_BRANCH}"
  printf 'susfs_commit=%q\n' "${susfs_commit}"
  printf 'susfs_reported_version=%q\n' "${susfs_reported_version}"
  printf 'susfs_url=%q\n' "${susfs_url}"
} | tee release/resolved-refs.env
