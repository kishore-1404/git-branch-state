# Changelog

All notable changes to `git-branch-state` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.0.0] — 2026-04-14

### Added
- Core branch-state management: automatic save/restore on branch switch
- Git hooks: `post-checkout`, `post-merge`, `post-rewrite`
- CLI commands: `init`, `deinit`, `add`, `remove`, `list`, `status`, `save`, `restore`, `clean`
- Per-repo and global installation modes
- `.agent` tracked by default on init
- Automatic `.gitignore` management for tracked directories
- Hook chaining (preserves existing Git hooks)
- Branch names with slashes supported (e.g., `feature/auth`)
- Bash and Zsh tab completions
- Curl-based installer and uninstaller
- Automated test suite with 20 tests
- GitHub Actions CI (Ubuntu + macOS)
- Debug mode via `GIT_BRANCH_STATE_DEBUG=1`
