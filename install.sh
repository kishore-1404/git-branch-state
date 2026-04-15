#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
# git-branch-state installer
# Usage: curl -fsSL https://raw.githubusercontent.com/user/git-branch-state/main/install.sh | bash
# ─────────────────────────────────────────────────────────────
set -euo pipefail

# ─── Config ──────────────────────────────────────────────────
REPO="user/git-branch-state"
BINARY_NAME="git-branch-state"
INSTALL_DIR="${GIT_BRANCH_STATE_INSTALL_DIR:-}"

# ─── Colors ──────────────────────────────────────────────────
if [[ -t 1 ]]; then
  RED='\033[0;31m'
  GREEN='\033[0;32m'
  YELLOW='\033[0;33m'
  CYAN='\033[0;36m'
  BOLD='\033[1m'
  DIM='\033[2m'
  RESET='\033[0m'
else
  RED='' GREEN='' YELLOW='' CYAN='' BOLD='' DIM='' RESET=''
fi

info()  { echo -e "${GREEN}●${RESET} $*"; }
warn()  { echo -e "${YELLOW}●${RESET} $*"; }
error() { echo -e "${RED}●${RESET} $*" >&2; }

# ─── Detect Install Directory ────────────────────────────────
detect_install_dir() {
  if [[ -n "$INSTALL_DIR" ]]; then
    echo "$INSTALL_DIR"
    return
  fi

  # Prefer ~/.local/bin (no sudo needed)
  if [[ -d "$HOME/.local/bin" ]]; then
    echo "$HOME/.local/bin"
    return
  fi

  # Try /usr/local/bin if writable
  if [[ -w "/usr/local/bin" ]]; then
    echo "/usr/local/bin"
    return
  fi

  # Fall back to creating ~/.local/bin
  echo "$HOME/.local/bin"
}

# ─── Check PATH ──────────────────────────────────────────────
ensure_in_path() {
  local dir="$1"

  if echo "$PATH" | tr ':' '\n' | grep -qx "$dir"; then
    return 0
  fi

  warn "${BOLD}${dir}${RESET} is not in your PATH."
  echo ""

  local shell_name
  shell_name="$(basename "${SHELL:-/bin/bash}")"

  local rc_file=""
  case "$shell_name" in
    bash) rc_file="$HOME/.bashrc" ;;
    zsh)  rc_file="$HOME/.zshrc" ;;
    fish) rc_file="$HOME/.config/fish/config.fish" ;;
  esac

  if [[ -n "$rc_file" ]]; then
    local export_line=""
    if [[ "$shell_name" == "fish" ]]; then
      export_line="set -gx PATH ${dir} \$PATH"
    else
      export_line="export PATH=\"${dir}:\$PATH\""
    fi

    echo -e "  Add this to ${BOLD}${rc_file}${RESET}:"
    echo ""
    echo -e "    ${CYAN}${export_line}${RESET}"
    echo ""
    echo -e "  Then run: ${BOLD}source ${rc_file}${RESET}"
  else
    echo -e "  Add ${BOLD}${dir}${RESET} to your PATH manually."
  fi
  echo ""
}

# ─── Download ────────────────────────────────────────────────
download() {
  local url="$1"
  local dest="$2"

  if command -v curl &>/dev/null; then
    curl -fsSL "$url" -o "$dest"
  elif command -v wget &>/dev/null; then
    wget -qO "$dest" "$url"
  else
    error "Neither curl nor wget found. Please install one and retry."
    exit 1
  fi
}

# ─── Main ────────────────────────────────────────────────────
main() {
  echo ""
  echo -e "${BOLD}${CYAN}  git-branch-state installer${RESET}"
  echo -e "${DIM}  Branch-specific local state for Git${RESET}"
  echo ""

  # Check for git
  if ! command -v git &>/dev/null; then
    error "Git is not installed. Please install Git first."
    exit 1
  fi

  local install_dir
  install_dir="$(detect_install_dir)"
  local install_path="${install_dir}/${BINARY_NAME}"

  # Check if already installed
  if [[ -f "$install_path" ]]; then
    local current_version
    current_version=$("$install_path" version 2>/dev/null || echo "unknown")
    warn "Already installed: ${current_version}"
    echo -e "  Upgrading..."
    echo ""
  fi

  # Create install directory
  mkdir -p "$install_dir"

  # Download
  info "Downloading git-branch-state..."
  local tmp
  tmp="$(mktemp)"
  local url="https://raw.githubusercontent.com/${REPO}/main/git-branch-state"
  download "$url" "$tmp"

  # Validate (basic check)
  if ! head -1 "$tmp" | grep -q "#!/usr/bin/env bash"; then
    rm -f "$tmp"
    error "Download failed or file is corrupt."
    exit 1
  fi

  # Install
  mv "$tmp" "$install_path"
  chmod +x "$install_path"

  info "Installed to: ${BOLD}${install_path}${RESET}"

  # Install shell completions
  local shell_name
  shell_name="$(basename "${SHELL:-/bin/bash}")"
  local completions_installed=false

  if [[ "$shell_name" == "bash" ]]; then
    local bash_comp_dir="${XDG_DATA_HOME:-$HOME/.local/share}/bash-completion/completions"
    mkdir -p "$bash_comp_dir"
    local comp_url="https://raw.githubusercontent.com/${REPO}/main/completions/git-branch-state.bash"
    if download "$comp_url" "${bash_comp_dir}/git-branch-state" 2>/dev/null; then
      completions_installed=true
      info "Bash completions installed."
    fi
  elif [[ "$shell_name" == "zsh" ]]; then
    local zsh_comp_dir="${HOME}/.zsh/completions"
    mkdir -p "$zsh_comp_dir"
    local comp_url="https://raw.githubusercontent.com/${REPO}/main/completions/_git-branch-state"
    if download "$comp_url" "${zsh_comp_dir}/_git-branch-state" 2>/dev/null; then
      completions_installed=true
      info "Zsh completions installed."
      # Check if fpath is configured
      if ! echo "$FPATH" | tr ':' '\n' | grep -qx "$zsh_comp_dir" 2>/dev/null; then
        echo -e "  ${DIM}Add to .zshrc: ${BOLD}fpath=(~/.zsh/completions \$fpath)${RESET}"
      fi
    fi
  fi

  echo ""

  # Verify PATH
  ensure_in_path "$install_dir"

  # Verify installation
  if command -v git-branch-state &>/dev/null; then
    local version
    version=$(git-branch-state version 2>/dev/null || echo "")
    info "Verified: ${BOLD}${version}${RESET}"
  fi

  echo -e "${BOLD}Quick Start:${RESET}"
  echo ""
  echo -e "  ${CYAN}cd your-repo${RESET}"
  echo -e "  ${CYAN}git branch-state init${RESET}"
  echo -e "  ${CYAN}git branch-state add .agent${RESET}"
  echo ""
  echo -e "${DIM}  Docs: https://github.com/${REPO}${RESET}"
  echo ""
}

main "$@"
