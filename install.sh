#!/bin/sh
# POSIX installer for bvim prebuilt release binaries.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/qapquiz/bvim/main/install.sh | sh
#
# Options / environment variables:
#   --version TAG      Release tag to install (default: $BVIM_VERSION or "latest")
#   --dir DIR          Install directory (default: $BVIM_INSTALL_DIR or "$HOME/.local/bin")
#   --no-plugins       Skip installing bundled plugins (or set BVIM_WITH_PLUGINS=0)
#   --repo OWNER/REPO  GitHub repository (default: $BVIM_REPO or "qapquiz/bvim")
#   -h, --help         Show this help
set -eu

REPO="${BVIM_REPO:-qapquiz/bvim}"
VERSION="${BVIM_VERSION:-latest}"
INSTALL_DIR="${BVIM_INSTALL_DIR:-${HOME:?HOME is not set}/.local/bin}"
WITH_PLUGINS="${BVIM_WITH_PLUGINS:-1}"

say() { printf '%s\n' "$*"; }
die() { printf 'bvim-install: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Usage: install.sh [options]

Options:
  --version TAG      Release tag to install (default: latest)
  --dir DIR          Install directory (default: ~/.local/bin)
  --no-plugins       Install only bvim (skip bundled plugins)
  --repo OWNER/REPO  GitHub repository (default: qapquiz/bvim)
  -h, --help         Show this help

Environment variables:
  BVIM_VERSION, BVIM_INSTALL_DIR, BVIM_WITH_PLUGINS, BVIM_REPO
EOF
}

parse_args() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --version)
        [ $# -ge 2 ] || die "--version requires an argument"
        VERSION=$2
        shift 2
        ;;
      --version=*)
        VERSION=${1#*=}
        shift
        ;;
      --dir)
        [ $# -ge 2 ] || die "--dir requires an argument"
        INSTALL_DIR=$2
        shift 2
        ;;
      --dir=*)
        INSTALL_DIR=${1#*=}
        shift
        ;;
      --repo)
        [ $# -ge 2 ] || die "--repo requires an argument"
        REPO=$2
        shift 2
        ;;
      --repo=*)
        REPO=${1#*=}
        shift
        ;;
      --no-plugins)
        WITH_PLUGINS=0
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        die "unknown option: $1 (try --help)"
        ;;
    esac
  done
}

detect_target() {
  os=$(uname -s)
  arch=$(uname -m)
  case "$os:$arch" in
    Linux:x86_64|Linux:amd64)    printf 'linux-x86_64\n' ;;
    Linux:aarch64|Linux:arm64)   printf 'linux-arm64\n' ;;
    Darwin:arm64|Darwin:aarch64) printf 'macos-arm64\n' ;;
    *)
      die "unsupported platform: $os/$arch (supported: linux-x86_64, linux-arm64, macos-arm64)"
      ;;
  esac
}

resolve_latest_version() {
  resolved=$(curl -fsSLI -o /dev/null -w '%{url_effective}' --proto '=https' --tlsv1.2 \
    "https://github.com/${REPO}/releases/latest")
  case "$resolved" in
    */releases/tag/*)
      tag=${resolved#*/releases/tag/}
      tag=${tag%%\?*}
      tag=${tag%%#*}
      [ -n "$tag" ] || die "could not determine latest release tag for ${REPO}"
      printf '%s\n' "$tag"
      ;;
    *)
      die "could not determine latest release for ${REPO}"
      ;;
  esac
}

verify_sha256() {
  file=$1
  sums=$2
  expected=$(awk -v f="$file" '$2 == f { print $1; exit }' "$sums")
  [ -n "$expected" ] || die "checksum entry for $file not found in SHA256SUMS.txt"

  if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum "$file" | awk '{ print $1 }')
  elif command -v shasum >/dev/null 2>&1; then
    actual=$(shasum -a 256 "$file" | awk '{ print $1 }')
  else
    die "neither sha256sum nor shasum found"
  fi

  [ "$actual" = "$expected" ] || die "checksum mismatch for $file (expected $expected, got $actual)"
}

install_bin() {
  src=$1
  name=$2
  dest="${INSTALL_DIR}/${name}"
  stage="${INSTALL_DIR}/.${name}.tmp.$$"

  cp "$src" "$stage"
  chmod 0755 "$stage"
  mv -f "$stage" "$dest"
  say "Installed ${name} to ${dest}"
}

main() {
  parse_args "$@"

  command -v curl >/dev/null 2>&1 || die "curl is required"
  command -v tar  >/dev/null 2>&1 || die "tar is required"

  if [ "$VERSION" = "latest" ]; then
    VERSION=$(resolve_latest_version)
  fi

  target=$(detect_target)
  archive="bvim-${target}.tar.gz"
  base="https://github.com/${REPO}/releases/download/${VERSION}"

  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT INT TERM

  say "Downloading ${archive} (${VERSION}) from ${REPO}..."
  curl -fsSL --proto '=https' --tlsv1.2 "${base}/${archive}" -o "${tmp}/${archive}"
  curl -fsSL --proto '=https' --tlsv1.2 "${base}/SHA256SUMS.txt" -o "${tmp}/SHA256SUMS.txt"

  (cd "$tmp" && verify_sha256 "$archive" "SHA256SUMS.txt")

  tar -xzf "${tmp}/${archive}" -C "$tmp"
  src_dir="${tmp}/bvim-${target}"
  [ -x "${src_dir}/bvim" ] || die "expected executable bvim binary in archive"

  mkdir -p "$INSTALL_DIR"
  install_bin "${src_dir}/bvim" "bvim"

  if [ "$WITH_PLUGINS" = "1" ]; then
    for plug in bvim-wordcount bvim-agent; do
      if [ -x "${src_dir}/${plug}" ]; then
        install_bin "${src_dir}/${plug}" "${plug}"
      fi
    done
  fi

  case ":${PATH:-}:" in
    *":${INSTALL_DIR}:"*) ;;
    *)
      say ""
      say "Add ${INSTALL_DIR} to your PATH:"
      say "  export PATH=\"${INSTALL_DIR}:\$PATH\""
      ;;
  esac
}

main "$@"
