# Contributing to git-branch-state

Thanks for your interest in contributing! Here's how to get started.

## Development Setup

```bash
# Clone the repo
git clone https://github.com/user/git-branch-state.git
cd git-branch-state

# The main script is a self-contained bash file
# No build step, no dependencies — just edit and test

# Add to PATH for testing
export PATH="$(pwd):$PATH"

# Run the test suite
bash tests/run.sh
```

## Running Tests

```bash
# Full test suite
bash tests/run.sh

# With debug output (see save/restore operations)
GIT_BRANCH_STATE_DEBUG=1 bash tests/run.sh
```

## Project Structure

```
git-branch-state
├── git-branch-state              # Main CLI script (the whole tool)
├── install.sh                    # Curl installer
├── uninstall.sh                  # Uninstaller
├── completions/
│   ├── git-branch-state.bash     # Bash completions
│   └── _git-branch-state         # Zsh completions
├── tests/
│   └── run.sh                    # Test suite
├── .github/workflows/
│   └── ci.yml                    # GitHub Actions CI
├── README.md
├── CONTRIBUTING.md
├── CHANGELOG.md
└── LICENSE
```

## Making Changes

1. Fork the repo and create a branch
2. Make your changes to `git-branch-state`
3. Add tests for new functionality in `tests/run.sh`
4. Run the test suite and ensure all tests pass
5. Submit a pull request

## Code Style

- Pure Bash (4.0+), no external dependencies beyond `git`, `cp`, `rm`, `sed`, `grep`
- Functions prefixed with `cmd_` for CLI commands
- Functions prefixed with `_` for internal helpers
- Use `debug` for debug output, `info`/`warn`/`error` for user-facing messages
- Keep hooks thin — they should delegate to the main script

## Adding a New Command

1. Add `cmd_yourcommand()` function in the Commands section
2. Add the case to `main()` at the bottom
3. Update `cmd_help()` with documentation
4. Add tab completion in both `completions/` files
5. Add test cases in `tests/run.sh`
6. Update `README.md`

## Reporting Bugs

Please include:
- Git version (`git --version`)
- Bash version (`bash --version`)
- OS and version
- Steps to reproduce
- Expected vs actual behavior
- Output with `GIT_BRANCH_STATE_DEBUG=1` enabled

## License

By contributing, you agree that your contributions will be licensed under the MIT License.
