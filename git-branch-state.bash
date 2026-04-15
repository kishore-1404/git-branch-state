#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
# Bash completion for git-branch-state
# Source this file or copy to /etc/bash_completion.d/
# ─────────────────────────────────────────────────────────────

_git_branch_state() {
  local cur prev commands
  COMPREPLY=()
  cur="${COMP_WORDS[COMP_CWORD]}"
  prev="${COMP_WORDS[COMP_CWORD-1]}"

  commands="init deinit add remove list status save restore clean version help"

  case "$prev" in
    git-branch-state|branch-state)
      COMPREPLY=($(compgen -W "$commands" -- "$cur"))
      return 0
      ;;
    init|deinit)
      COMPREPLY=($(compgen -W "--global --force" -- "$cur"))
      return 0
      ;;
    add)
      # Complete directories in repo root
      COMPREPLY=($(compgen -d -- "$cur"))
      return 0
      ;;
    remove|rm)
      # Complete from tracked directories
      if git rev-parse --git-dir &>/dev/null; then
        local config
        config="$(git rev-parse --git-dir)/branch-state/config"
        if [[ -f "$config" ]]; then
          local tracked
          tracked=$(grep -v '^\s*$' "$config" | grep -v '^\s*#')
          COMPREPLY=($(compgen -W "$tracked" -- "$cur"))
        fi
      fi
      return 0
      ;;
    clean)
      # Complete from stored branch names + --all flag
      if git rev-parse --git-dir &>/dev/null; then
        local store_dir
        store_dir="$(git rev-parse --git-dir)/branch-state/store"
        if [[ -d "$store_dir" ]]; then
          local branches=""
          for dir in "$store_dir"/*/; do
            [[ -d "$dir" ]] || continue
            local name
            name=$(basename "$dir" | sed 's|--|/|g')
            branches="$branches $name"
          done
          COMPREPLY=($(compgen -W "$branches --all" -- "$cur"))
        else
          COMPREPLY=($(compgen -W "--all" -- "$cur"))
        fi
      fi
      return 0
      ;;
  esac

  # Default: complete commands
  if [[ ${COMP_CWORD} -eq 1 ]] || [[ "${COMP_WORDS[1]}" == "branch-state" && ${COMP_CWORD} -eq 2 ]]; then
    COMPREPLY=($(compgen -W "$commands" -- "$cur"))
  fi
}

# Register for both direct invocation and git subcommand
complete -F _git_branch_state git-branch-state

# Hook into git's completion system if available
if type __git_complete &>/dev/null; then
  __git_complete "git branch-state" _git_branch_state
fi
