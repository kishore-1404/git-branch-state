#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
# git-branch-state uninstaller
# Usage: curl -fsSL https://raw.githubusercontent.com/user/git-branch-state/main/uninstall.sh | bash
# ─────────────────────────────────────────────────────────────
set -euo pipefail

BINARY_NAME="git-branch-state"

if [[ -t 1 ]]; then
  RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[0;33m'
  CYAN='\033[0;36m'; BOLD='\033[1m'; DIM='\033[2m'; RESET='\033[0m'
else
  RED='' GREEN='' YELLOW='' CYAN='' BOLD='' DIM='' RESET=''
fi

info()  { echo -e "${GREEN}●${RESET} $*"; }
warn()  { echo -e "${YELLOW}●${RESET} $*"; }
error() { echo -e "${RED}●${RESET} $*" >&2; }

main() {
  echo ""
  echo -e "${BOLD}${CYAN}  git-branch-state uninstaller${RESET}"
  echo ""

  # Find binary
  local bin_path
  bin_path="$(command -v "$BINARY_NAME" 2>/dev/null || true)"

  if [[ -z "$bin_path" ]]; then
    # Try common locations
    for dir in "$HOME/.local/bin" "/usr/local/bin"; do
      if [[ -f "${dir}/${BINARY_NAME}" ]]; then
        bin_path="${dir}/${BINARY_NAME}"
        break
      fi
    done
  fi

  if [[ -z "$bin_path" ]]; then
    warn "git-branch-state is not installed."
    return 0
  fi

  # Remove global hooks if set
  local global_hooks_dir="${XDG_CONFIG_HOME:-$HOME/.config}/git-branch-state/hooks"
  local current_hooks_path
  current_hooks_path="$(git config --global core.hooksPath 2>/dev/null || true)"

  if [[ "$current_hooks_path" == "$global_hooks_dir" ]]; then
    git config --global --unset core.hooksPath 2>/dev/null || true
    rm -rf "$global_hooks_dir"
    info "Removed global hooks configuration."
  fi

  # Remove global config dir
  local config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/git-branch-state"
  if [[ -d "$config_dir" ]]; then
    rm -rf "$config_dir"
    info "Removed config directory: ${config_dir}"
  fi

  # Remove binary
  rm -f "$bin_path"
  info "Removed: ${BOLD}${bin_path}${RESET}"

  echo ""
  warn "Per-repo state in ${BOLD}.git/branch-state/${RESET} was preserved."
  echo -e "  ${DIM}Remove manually if needed: rm -rf .git/branch-state${RESET}"
  echo ""
  info "git-branch-state has been uninstalled."
  echo ""
}

main "$@"
