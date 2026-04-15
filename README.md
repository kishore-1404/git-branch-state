# git-branch-state

**Branch-specific local state for Git — without commits.**

Make your local files follow your Git branches.

---

Git tracks code. But it can't give you different local files per branch. `git-branch-state` fills that gap — it automatically saves and restores directories like `.agent/`, `.env.local`, or `.cache/` when you switch branches, without ever touching Git history.

## The Problem

| What you need | Git support |
|---|---|
| Different local config per branch | ❌ |
| Local-only files tied to branches | ❌ |
| State that follows branch switching | ❌ |

**git-branch-state solves this.**

## How It Works

```bash
git checkout feature-x     # Your .agent/ is saved, feature-x's .agent/ is restored
git checkout main          # feature-x's .agent/ is saved, main's .agent/ is restored
```

That's it. Fully automatic via Git hooks.

- **Saves** tracked directories when you leave a branch
- **Restores** them when you return
- **Stores** everything locally in `.git/branch-state/`
- **Never** stages, commits, or pushes anything

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/kishore-1404/git-branch-state/main/install.sh | bash
```

### Manual Install

```bash
# Download the script
curl -fsSL https://raw.githubusercontent.com/kishore-1404/git-branch-state/main/git-branch-state -o ~/.local/bin/git-branch-state

# Make it executable
chmod +x ~/.local/bin/git-branch-state

# Ensure ~/.local/bin is in your PATH
```

### Uninstall

```bash
curl -fsSL https://raw.githubusercontent.com/kishore-1404/git-branch-state/main/uninstall.sh | bash
```

## Quick Start

```bash
# Initialize in your repo
cd your-repo
git branch-state init

# .agent is tracked by default. Add more directories:
git branch-state add .env.local
git branch-state add .cache

# That's it. Switch branches and your state follows.
git checkout -b feature-x
# → .agent/ state saved for main, fresh start on feature-x

echo "feature-x context" > .agent/context.md
git checkout main
# → .agent/ now has main's original content

git checkout feature-x
# → .agent/context.md is back with "feature-x context"
```

## Commands

### Setup

```bash
git branch-state init              # Set up hooks in current repo
git branch-state init --global     # Set up global hooks (all repos)
git branch-state deinit            # Remove hooks from current repo
git branch-state deinit --global   # Remove global hooks
```

### Track Directories

```bash
git branch-state add <dir>                   # Start tracking a directory
git branch-state add .env.local .cache .notes # Track multiple at once
git branch-state remove <dir>                # Stop tracking
git branch-state list                        # Show tracked directories
```

### State Management

```bash
git branch-state status            # Full overview: branch, tracked dirs, stored state
git branch-state save              # Manually save current state
git branch-state restore           # Manually restore (useful after stash pop)
git branch-state clean <branch>    # Remove stored state for a branch
git branch-state clean --all       # Remove all stored state
```

## Use Cases

### AI Agent Context (`.agent/`)
Keep different AI contexts, memory files, and configurations per branch. Your agent remembers what you were working on when you return to a branch.

### Environment Files (`.env.local`)
Different API keys, database URLs, or feature flags per branch. No more manually editing `.env.local` when switching between features.

### Build Cache (`.cache/`)
Branch-specific build artifacts. Switch from a React branch to a Vue branch without cache conflicts.

### Working Notes (`.notes/`)
Keep branch-specific TODO lists, scratch files, and design notes that travel with the branch.

## Supported Git Events

`git-branch-state` responds to:

| Event | Hook | What Happens |
|---|---|---|
| `git checkout` / `git switch` | `post-checkout` | Save old state → restore new state |
| `git merge` | `post-merge` | Restore current branch state |
| `git rebase` | `post-rewrite` | Restore current branch state |
| `git stash pop` | — | Run `git branch-state restore` manually |

## How State is Stored

Everything lives inside `.git/branch-state/` (never committed):

```text
.git/branch-state/
├── config                    # Tracked directories (one per line)
└── store/
    ├── main/
    │   └── .agent/           # main's .agent state
    ├── feature--auth/
    │   └── .agent/           # feature/auth's .agent state
    └── develop/
        ├── .agent/
        └── .cache/
```

Branch names with slashes (`feature/auth`) are stored with double dashes (`feature--auth`).

## Global vs Per-Repo Setup

### Per-Repo (recommended)
```bash
cd my-repo
git branch-state init
```
Installs hooks only in this repository. Safe, isolated, no side effects.

### Global
```bash
git branch-state init --global
```
Sets `core.hooksPath` globally — all repos get `git-branch-state` hooks.  
Note: this overrides repo-local hooks in `.git/hooks/`.

## .gitignore

When you track a directory, `git branch-state` automatically adds it to your `.gitignore`. Entries are managed between marker comments:

```gitignore
# git-branch-state tracked dirs
/.agent/
/.env.local/
# end-git-branch-state
```

## Shell Completions

Tab completions are installed automatically for your detected shell. For manual setup:

### Bash
```bash
# Download to bash completions directory
mkdir -p ~/.local/share/bash-completion/completions
curl -fsSL https://raw.githubusercontent.com/kishore-1404/git-branch-state/main/completions/git-branch-state.bash \
  -o ~/.local/share/bash-completion/completions/git-branch-state
```

### Zsh
```bash
# Download to zsh completions directory
mkdir -p ~/.zsh/completions
curl -fsSL https://raw.githubusercontent.com/kishore-1404/git-branch-state/main/completions/_git-branch-state \
  -o ~/.zsh/completions/_git-branch-state

# Add to .zshrc (if not already there)
echo 'fpath=(~/.zsh/completions $fpath)' >> ~/.zshrc
```

## Debugging

Enable debug output:

```bash
GIT_BRANCH_STATE_DEBUG=1 git checkout feature-x
```

This shows exactly what's being saved and restored.

## FAQ

**Does this affect Git history?**  
No. Everything is stored in `.git/branch-state/`, which Git ignores by design.

**What happens on a new branch?**  
The first time you switch to a new branch, your current tracked directories stay as-is (inherited from the parent branch). Once you switch away, the state is saved and restored on return.

**What if I delete a branch?**  
The stored state persists until you clean it: `git branch-state clean <branch-name>`.

**Does this work with worktrees?**  
Each worktree has its own `.git` directory (or link), so each gets independent state. Yes, it works.

**Can multiple tracked directories be different per branch?**  
The list of *tracked* directories is shared (per repo). The *contents* of those directories are branch-specific.

**What about stash pop?**  
`git stash pop` doesn't trigger Git hooks. Run `git branch-state restore` after a stash pop to sync state.

## What This Is NOT

- ❌ Not a Git replacement
- ❌ Not version control for local files
- ❌ Not syncing across machines
- ❌ Not for shared/collaborative data

It is strictly: **local, ephemeral, branch-scoped state.**

## Requirements

- Git 2.9+ (hooks support)
- Bash 4+
- macOS, Linux, or WSL

## Development

```bash
# Clone and test
git clone https://github.com/kishore-1404/git-branch-state.git
cd git-branch-state
bash tests/run.sh
```

The test suite covers branch switching, nested directories, hook chaining, and error handling.

## Contributing

Contributions are welcome! See [CONTRIBUTING.md](CONTRIBUTING.md) for details.

## License

MIT — see [LICENSE](LICENSE)
