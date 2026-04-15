<div align="center">

# 🌿 git-branch-state

### **Branch-specific local state for Git — without commits**

<p align="center">
  <em>Switch branches. Keep your local context intact. Automatically.</em>
</p>

<p align="center">
  <a href="https://github.com/kishore-1404/git-branch-state/blob/main/LICENSE">
    <img alt="License" src="https://img.shields.io/github/license/kishore-1404/git-branch-state?style=for-the-badge">
  </a>
  <a href="https://github.com/kishore-1404/git-branch-state/stargazers">
    <img alt="Stars" src="https://img.shields.io/github/stars/kishore-1404/git-branch-state?style=for-the-badge">
  </a>
  <a href="https://github.com/kishore-1404/git-branch-state/network/members">
    <img alt="Forks" src="https://img.shields.io/github/forks/kishore-1404/git-branch-state?style=for-the-badge">
  </a>
  <a href="https://github.com/kishore-1404/git-branch-state/issues">
    <img alt="Issues" src="https://img.shields.io/github/issues/kishore-1404/git-branch-state?style=for-the-badge">
  </a>
</p>

</div>

---

## ✨ Why this exists

Git is incredible at tracking **code**, but it does not natively track branch-specific local runtime context like:

- `.agent/` memory and prompts
- `.env.local` secrets/config
- `.cache/` build artifacts
- scratch notes and branch-local files

That’s where **`git-branch-state`** comes in.

> It automatically saves and restores local directories per branch, so your local workspace follows your Git branch — without touching commits, history, or remotes.

---

## 🎬 See it in action

> Replace this placeholder with your demo GIF (recommended: 10–20 sec loop)

<p align="center">
  <img src="https://raw.githubusercontent.com/kishore-1404/git-branch-state/main/assets/demo.gif" alt="git-branch-state demo" width="900"/>
</p>

### What you see above:
- switch to `feature-x` → branch-local `.agent/` appears  
- switch back to `main` → `main` context is restored  
- zero commits, zero stash juggling, zero manual copy/paste  

---

## 🧠 The core idea

```bash
git checkout feature-x   # saves current branch local state, restores feature-x state
git checkout main        # saves feature-x state, restores main state
```

That’s it.  
`git-branch-state` runs via Git hooks and keeps local state under:

```text
.git/branch-state/
```

✅ Local only  
✅ Branch scoped  
✅ Automatic  
✅ Git-history safe  

---

## ���� Feature highlights

- 🪝 **Hook-based automation** (`post-checkout`, `post-merge`, `post-rewrite`)
- 🧩 **Track one or many directories** (`.agent`, `.env.local`, `.cache`, `.notes`, ...)
- 🔒 **Never staged/committed/pushed** (stored under `.git/`)
- 🌍 **Per-repo or global setup**
- 🧹 **State cleanup commands**
- ⚡ **Simple CLI with shell completions**

---

## 🚀 Installation

### One-line install

```bash
curl -fsSL https://raw.githubusercontent.com/kishore-1404/git-branch-state/main/install.sh | bash
```

### Manual install

```bash
curl -fsSL https://raw.githubusercontent.com/kishore-1404/git-branch-state/main/git-branch-state -o ~/.local/bin/git-branch-state
chmod +x ~/.local/bin/git-branch-state
```

### Uninstall

```bash
curl -fsSL https://raw.githubusercontent.com/kishore-1404/git-branch-state/main/uninstall.sh | bash
```

---

## ⚡ 60-second quick start

```bash
# 1) inside your repo
git branch-state init

# 2) track local-only files/folders
git branch-state add .env.local .cache .notes

# 3) switch branches as usual
git checkout -b feature-x
```

Now each branch gets its own saved local state automatically.

---

## 🛠 Command reference

### Setup

```bash
git branch-state init
git branch-state init --global
git branch-state deinit
git branch-state deinit --global
```

### Track directories

```bash
git branch-state add <dir>
git branch-state add .env.local .cache .notes
git branch-state remove <dir>
git branch-state list
```

### State operations

```bash
git branch-state status
git branch-state save
git branch-state restore
git branch-state clean <branch>
git branch-state clean --all
```

---

## 🧪 Real-world use cases

### 🤖 AI workflows (`.agent/`)
Keep branch-specific prompts, memory, and context.  
When you return to a branch, your AI session context returns too.

### 🔐 Environment configs (`.env.local`)
Different API keys, toggles, and endpoints per branch without edits every time.

### 🏗 Build outputs (`.cache/`)
Avoid cache collisions across branches with different stacks/dependencies.

### 📝 Local planning (`.notes/`)
Maintain branch-scoped TODOs and scratch notes.

---

## ⚙️ Events & hook behavior

| Git event | Hook | Action |
|---|---|---|
| `git checkout` / `git switch` | `post-checkout` | save old state → restore new |
| `git merge` | `post-merge` | restore current branch |
| `git rebase` | `post-rewrite` | restore current branch |
| `git stash pop` | _(no hook)_ | run `git branch-state restore` manually |

---

## 🗂 Storage model

All state is stored inside `.git/branch-state/` (never committed):

```text
.git/branch-state/
├── config
└── store/
    ├── main/
    │   └── .agent/
    ├── feature--auth/
    │   └── .agent/
    └── develop/
        ├── .agent/
        └── .cache/
```

> Branch names with `/` are encoded as `--` (e.g. `feature/auth` → `feature--auth`).

---

## 🌍 Global vs per-repo

### Per-repo (recommended)
```bash
git branch-state init
```

### Global
```bash
git branch-state init --global
```

> Global mode sets `core.hooksPath` and may override existing hook setup in other repos.

---

## 🧾 `.gitignore` integration

Tracked entries are auto-managed in `.gitignore` between markers:

```gitignore
# git-branch-state tracked dirs
/.agent/
/.env.local/
# end-git-branch-state
```

---

## 🐚 Shell completions

### Bash
```bash
mkdir -p ~/.local/share/bash-completion/completions
curl -fsSL https://raw.githubusercontent.com/kishore-1404/git-branch-state/main/completions/git-branch-state.bash \
  -o ~/.local/share/bash-completion/completions/git-branch-state
```

### Zsh
```bash
mkdir -p ~/.zsh/completions
curl -fsSL https://raw.githubusercontent.com/kishore-1404/git-branch-state/main/completions/_git-branch-state \
  -o ~/.zsh/completions/_git-branch-state
echo 'fpath=(~/.zsh/completions $fpath)' >> ~/.zshrc
```

---

## 🩺 Debug mode

```bash
GIT_BRANCH_STATE_DEBUG=1 git checkout feature-x
```

Shows detailed save/restore flow.

---

## ❓FAQ

**Does this affect commits or Git history?**  
No. Everything is local in `.git/branch-state/`.

**What happens on a brand-new branch?**  
First switch inherits current state; subsequent switches persist independently.

**Does deleting a branch delete its local state?**  
No. Clean manually with `git branch-state clean <branch>`.

**Does it work with worktrees?**  
Yes. Worktrees maintain independent Git directories/state.

**Why not just `git stash`?**  
`stash` is manual and snapshot-based.  
`git-branch-state` is automatic, branch-bound, and continuous.

---

## ✅ Requirements

- Git 2.9+
- Bash 4+
- macOS, Linux, or WSL

---

## 🧱 Development

```bash
git clone https://github.com/kishore-1404/git-branch-state.git
cd git-branch-state
bash tests/run.sh
```

---

## 🤝 Contributing

Contributions are welcome!  
Please read [CONTRIBUTING.md](CONTRIBUTING.md).

---

## 📄 License

MIT — see [LICENSE](LICENSE)

---

<div align="center">
  <sub>Made with care for developers who context-switch fast ⚡</sub>
</div>
