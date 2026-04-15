#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
# git-branch-state test suite
# Usage: ./tests/run.sh
# ─────────────────────────────────────────────────────────────
set -euo pipefail

# ─── Setup ───────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PATH="${SCRIPT_DIR}:$PATH"

TEST_DIR=$(mktemp -d)
PASS=0
FAIL=0
TOTAL=0

# ─── Colors ──────────────────────────────────────────────────
if [[ -t 1 ]]; then
  RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[0;33m'
  BOLD='\033[1m'; DIM='\033[2m'; RESET='\033[0m'
else
  RED='' GREEN='' YELLOW='' BOLD='' DIM='' RESET=''
fi

# ─── Test Helpers ────────────────────────────────────────────
setup_repo() {
  local name="${1:-test-repo}"
  local dir="${TEST_DIR}/${name}"
  rm -rf "$dir"
  mkdir -p "$dir"
  cd "$dir"
  git init -q
  git config user.email "test@test.com"
  git config user.name "Test User"
  echo "init" > file.txt
  git add file.txt
  git commit -q -m "initial commit"
  echo "$dir"
}

assert_eq() {
  local actual="$1"
  local expected="$2"
  local message="${3:-}"
  TOTAL=$((TOTAL + 1))
  if [[ "$actual" == "$expected" ]]; then
    PASS=$((PASS + 1))
    echo -e "  ${GREEN}✓${RESET} ${message}"
  else
    FAIL=$((FAIL + 1))
    echo -e "  ${RED}✗${RESET} ${message}"
    echo -e "    ${DIM}expected: ${expected}${RESET}"
    echo -e "    ${DIM}actual:   ${actual}${RESET}"
  fi
}

assert_file_exists() {
  local path="$1"
  local message="${2:-File exists: $path}"
  TOTAL=$((TOTAL + 1))
  if [[ -e "$path" ]]; then
    PASS=$((PASS + 1))
    echo -e "  ${GREEN}✓${RESET} ${message}"
  else
    FAIL=$((FAIL + 1))
    echo -e "  ${RED}✗${RESET} ${message} (not found)"
  fi
}

assert_file_not_exists() {
  local path="$1"
  local message="${2:-File not exists: $path}"
  TOTAL=$((TOTAL + 1))
  if [[ ! -e "$path" ]]; then
    PASS=$((PASS + 1))
    echo -e "  ${GREEN}✓${RESET} ${message}"
  else
    FAIL=$((FAIL + 1))
    echo -e "  ${RED}✗${RESET} ${message} (exists but shouldn't)"
  fi
}

assert_file_content() {
  local path="$1"
  local expected="$2"
  local message="${3:-}"
  local actual
  actual="$(cat "$path" 2>/dev/null || echo '__FILE_NOT_FOUND__')"
  assert_eq "$actual" "$expected" "$message"
}

# ─── Tests ───────────────────────────────────────────────────

test_version() {
  echo -e "\n${BOLD}Test: version${RESET}"
  local out
  out=$(git-branch-state version)
  assert_eq "$out" "git-branch-state v1.0.0" "Version output"
}

test_init() {
  echo -e "\n${BOLD}Test: init${RESET}"
  local repo
  repo=$(setup_repo "init-test")
  cd "$repo"

  git-branch-state init &>/dev/null

  assert_file_exists ".git/hooks/post-checkout" "post-checkout hook installed"
  assert_file_exists ".git/hooks/post-merge" "post-merge hook installed"
  assert_file_exists ".git/hooks/post-rewrite" "post-rewrite hook installed"
  assert_file_exists ".git/branch-state/config" "Config file created"
  assert_file_exists ".git/branch-state/current-branch" "Branch tracking file created"
  assert_file_exists ".git/branch-state/store" "Store directory created"

  local tracked
  tracked=$(cat .git/branch-state/config)
  assert_eq "$tracked" ".agent" "Default tracked directory is .agent"

  # Check .gitignore
  assert_file_exists ".gitignore" ".gitignore created"
  local has_agent
  has_agent=$(grep -c "/.agent/" .gitignore || true)
  assert_eq "$has_agent" "1" ".agent in .gitignore"
}

test_init_idempotent() {
  echo -e "\n${BOLD}Test: init idempotent${RESET}"
  local repo
  repo=$(setup_repo "init-idem-test")
  cd "$repo"

  git-branch-state init &>/dev/null
  git-branch-state init &>/dev/null

  # Should not duplicate hooks
  local count
  count=$(grep -cF ">>> git-branch-state-hook >>>" .git/hooks/post-checkout || true)
  assert_eq "$count" "1" "Hook not duplicated on re-init"
}

test_add_remove() {
  echo -e "\n${BOLD}Test: add/remove${RESET}"
  local repo
  repo=$(setup_repo "add-test")
  cd "$repo"

  git-branch-state init &>/dev/null
  git-branch-state add .env.local .cache &>/dev/null

  local config
  config=$(cat .git/branch-state/config | sort)
  local expected
  expected=$(printf ".agent\n.cache\n.env.local")
  assert_eq "$config" "$expected" "All dirs tracked after add"

  git-branch-state remove .cache &>/dev/null
  config=$(cat .git/branch-state/config | sort | grep -v '^\s*$')
  expected=$(printf ".agent\n.env.local")
  assert_eq "$config" "$expected" ".cache removed from tracking"
}

test_basic_branch_switch() {
  echo -e "\n${BOLD}Test: basic branch switch${RESET}"
  local repo
  repo=$(setup_repo "switch-test")
  cd "$repo"

  git-branch-state init &>/dev/null

  # Create content on master
  mkdir -p .agent
  echo "master-data" > .agent/context.md

  # Switch to feature branch
  git checkout -q -b feature-x

  # Should inherit
  assert_file_content ".agent/context.md" "master-data" "New branch inherits parent state"

  # Modify on feature
  echo "feature-x-data" > .agent/context.md

  # Switch back to master
  git checkout -q master
  assert_file_content ".agent/context.md" "master-data" "Master state restored"

  # Switch back to feature
  git checkout -q feature-x
  assert_file_content ".agent/context.md" "feature-x-data" "Feature state restored"

  # Back to master again
  git checkout -q master
  assert_file_content ".agent/context.md" "master-data" "Master state stable on re-visit"
}

test_multiple_tracked_dirs() {
  echo -e "\n${BOLD}Test: multiple tracked directories${RESET}"
  local repo
  repo=$(setup_repo "multi-dir-test")
  cd "$repo"

  git-branch-state init &>/dev/null
  git-branch-state add .notes .env.local &>/dev/null

  # Create content on master
  mkdir -p .agent .notes .env.local
  echo "master-agent" > .agent/data
  echo "master-notes" > .notes/data
  echo "master-env" > .env.local/data

  # Switch to feature
  git checkout -q -b feature

  # Modify all dirs
  echo "feature-agent" > .agent/data
  echo "feature-notes" > .notes/data
  echo "feature-env" > .env.local/data

  # Switch back
  git checkout -q master
  assert_file_content ".agent/data" "master-agent" ".agent restored for master"
  assert_file_content ".notes/data" "master-notes" ".notes restored for master"
  assert_file_content ".env.local/data" "master-env" ".env.local restored for master"
}

test_empty_dir_on_initial_branch() {
  echo -e "\n${BOLD}Test: empty dir on initial branch${RESET}"
  local repo
  repo=$(setup_repo "empty-test")
  cd "$repo"

  git-branch-state init &>/dev/null

  # NO .agent on master
  git checkout -q -b feature
  mkdir -p .agent
  echo "feature-only" > .agent/data

  # Back to master — .agent should NOT exist
  git checkout -q master
  assert_file_not_exists ".agent" "Master has no .agent (correctly)"

  # Back to feature — .agent should be restored
  git checkout -q feature
  assert_file_content ".agent/data" "feature-only" "Feature .agent restored"
}

test_three_branches() {
  echo -e "\n${BOLD}Test: three branches${RESET}"
  local repo
  repo=$(setup_repo "three-branch-test")
  cd "$repo"

  git-branch-state init &>/dev/null

  mkdir -p .agent
  echo "main" > .agent/data

  git checkout -q -b branch-a
  echo "branch-a" > .agent/data

  git checkout -q -b branch-b
  echo "branch-b" > .agent/data

  git checkout -q master
  assert_file_content ".agent/data" "main" "Master correct after 3 branches"

  git checkout -q branch-a
  assert_file_content ".agent/data" "branch-a" "Branch-a correct"

  git checkout -q branch-b
  assert_file_content ".agent/data" "branch-b" "Branch-b correct"
}

test_nested_branch_name() {
  echo -e "\n${BOLD}Test: nested branch names (feature/foo)${RESET}"
  local repo
  repo=$(setup_repo "nested-name-test")
  cd "$repo"

  git-branch-state init &>/dev/null

  mkdir -p .agent
  echo "main" > .agent/data

  git checkout -q -b feature/auth/login
  echo "login" > .agent/data

  git checkout -q master
  assert_file_content ".agent/data" "main" "Master restored from nested branch"

  git checkout -q feature/auth/login
  assert_file_content ".agent/data" "login" "Nested branch state restored"
}

test_manual_save_restore() {
  echo -e "\n${BOLD}Test: manual save/restore${RESET}"
  local repo
  repo=$(setup_repo "manual-test")
  cd "$repo"

  git-branch-state init &>/dev/null

  mkdir -p .agent
  echo "saved" > .agent/data
  git-branch-state save &>/dev/null

  echo "modified" > .agent/data
  assert_file_content ".agent/data" "modified" "File modified"

  git-branch-state restore &>/dev/null
  assert_file_content ".agent/data" "saved" "File restored after manual restore"
}

test_clean_branch() {
  echo -e "\n${BOLD}Test: clean branch state${RESET}"
  local repo
  repo=$(setup_repo "clean-test")
  cd "$repo"

  git-branch-state init &>/dev/null

  mkdir -p .agent
  echo "main" > .agent/data

  git checkout -q -b temp
  echo "temp" > .agent/data
  git checkout -q master

  # Verify stored
  assert_file_exists ".git/branch-state/store/temp" "Temp branch state stored"

  # Clean
  git-branch-state clean temp &>/dev/null
  assert_file_not_exists ".git/branch-state/store/temp" "Temp branch state cleaned"
}

test_clean_all() {
  echo -e "\n${BOLD}Test: clean all state${RESET}"
  local repo
  repo=$(setup_repo "clean-all-test")
  cd "$repo"

  git-branch-state init &>/dev/null

  mkdir -p .agent
  echo "main" > .agent/data

  git checkout -q -b a && echo "a" > .agent/data
  git checkout -q -b b && echo "b" > .agent/data
  git checkout -q master

  git-branch-state clean --all &>/dev/null

  local count
  count=$(find .git/branch-state/store -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')
  assert_eq "$count" "0" "All stored state cleaned"
}

test_deinit() {
  echo -e "\n${BOLD}Test: deinit${RESET}"
  local repo
  repo=$(setup_repo "deinit-test")
  cd "$repo"

  git-branch-state init &>/dev/null
  git-branch-state deinit &>/dev/null

  # Hooks should be removed
  assert_file_not_exists ".git/hooks/post-checkout" "post-checkout removed"
  assert_file_not_exists ".git/hooks/post-merge" "post-merge removed"
  assert_file_not_exists ".git/hooks/post-rewrite" "post-rewrite removed"

  # Store should be preserved
  assert_file_exists ".git/branch-state" "State directory preserved"
}

test_hook_chaining() {
  echo -e "\n${BOLD}Test: hook chaining (existing hooks preserved)${RESET}"
  local repo
  repo=$(setup_repo "chain-test")
  cd "$repo"

  # Create an existing post-checkout hook
  mkdir -p .git/hooks
  cat > .git/hooks/post-checkout <<'EOF'
#!/usr/bin/env bash
echo "EXISTING_HOOK_RAN" >> /tmp/git-bs-test-chain
EOF
  chmod +x .git/hooks/post-checkout

  git-branch-state init &>/dev/null

  # Hook should contain both
  local has_existing
  has_existing=$(grep -c "EXISTING_HOOK_RAN" .git/hooks/post-checkout || true)
  assert_eq "$has_existing" "1" "Existing hook preserved"

  local has_ours
  has_ours=$(grep -cF ">>> git-branch-state-hook >>>" .git/hooks/post-checkout || true)
  assert_eq "$has_ours" "1" "Our hook added alongside"
}

test_status() {
  echo -e "\n${BOLD}Test: status command${RESET}"
  local repo
  repo=$(setup_repo "status-test")
  cd "$repo"

  git-branch-state init &>/dev/null
  mkdir -p .agent
  echo "data" > .agent/data

  local out
  out=$(git-branch-state status 2>&1)

  TOTAL=$((TOTAL + 1))
  if echo "$out" | grep -q "Branch:" && echo "$out" | grep -q ".agent"; then
    PASS=$((PASS + 1))
    echo -e "  ${GREEN}✓${RESET} Status shows branch and tracked dirs"
  else
    FAIL=$((FAIL + 1))
    echo -e "  ${RED}✗${RESET} Status output incomplete"
  fi
}

test_list() {
  echo -e "\n${BOLD}Test: list command${RESET}"
  local repo
  repo=$(setup_repo "list-test")
  cd "$repo"

  git-branch-state init &>/dev/null
  git-branch-state add .notes &>/dev/null

  local out
  out=$(git-branch-state list 2>&1)

  TOTAL=$((TOTAL + 1))
  if echo "$out" | grep -q ".agent" && echo "$out" | grep -q ".notes"; then
    PASS=$((PASS + 1))
    echo -e "  ${GREEN}✓${RESET} List shows all tracked dirs"
  else
    FAIL=$((FAIL + 1))
    echo -e "  ${RED}✗${RESET} List output incomplete"
  fi
}

test_gitignore_update() {
  echo -e "\n${BOLD}Test: .gitignore updates${RESET}"
  local repo
  repo=$(setup_repo "gitignore-test")
  cd "$repo"

  git-branch-state init &>/dev/null
  git-branch-state add .env.local &>/dev/null

  local has_agent
  has_agent=$(grep -c "/.agent/" .gitignore || true)
  assert_eq "$has_agent" "1" ".agent in .gitignore"

  local has_env
  has_env=$(grep -c "/.env.local/" .gitignore || true)
  assert_eq "$has_env" "1" ".env.local added to .gitignore"

  # Adding a third dir should update block, not duplicate
  git-branch-state add .cache &>/dev/null
  has_agent=$(grep -c "/.agent/" .gitignore || true)
  assert_eq "$has_agent" "1" ".agent not duplicated after re-add"
}

test_subdirectory_content() {
  echo -e "\n${BOLD}Test: nested subdirectory content${RESET}"
  local repo
  repo=$(setup_repo "subdir-test")
  cd "$repo"

  git-branch-state init &>/dev/null

  # Create nested content
  mkdir -p .agent/memories/long-term
  echo "root-file" > .agent/config.yaml
  echo "memory-1" > .agent/memories/session.json
  echo "deep" > .agent/memories/long-term/archive.json

  git checkout -q -b feature
  echo "feature-config" > .agent/config.yaml
  echo "feature-mem" > .agent/memories/session.json

  git checkout -q master
  assert_file_content ".agent/config.yaml" "root-file" "Root file restored"
  assert_file_content ".agent/memories/session.json" "memory-1" "Nested file restored"
  assert_file_content ".agent/memories/long-term/archive.json" "deep" "Deep nested file restored"
}

test_git_switch() {
  echo -e "\n${BOLD}Test: git switch command${RESET}"
  local repo
  repo=$(setup_repo "switch-cmd-test")
  cd "$repo"

  git-branch-state init &>/dev/null

  mkdir -p .agent
  echo "main" > .agent/data

  git switch -q -c feature 2>/dev/null || git checkout -q -b feature
  echo "feature" > .agent/data

  git switch -q master 2>/dev/null || git checkout -q master
  assert_file_content ".agent/data" "main" "State works with git switch"
}

test_not_a_repo() {
  echo -e "\n${BOLD}Test: error outside git repo${RESET}"
  cd /tmp
  local out
  out=$(git-branch-state init 2>&1 || true)

  TOTAL=$((TOTAL + 1))
  if echo "$out" | grep -qi "not a git"; then
    PASS=$((PASS + 1))
    echo -e "  ${GREEN}✓${RESET} Correct error outside git repo"
  else
    FAIL=$((FAIL + 1))
    echo -e "  ${RED}✗${RESET} Should error outside git repo"
  fi
}

# ─── Run All Tests ───────────────────────────────────────────
main() {
  echo -e "${BOLD}${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
  echo -e "${BOLD}  git-branch-state test suite${RESET}"
  echo -e "${BOLD}${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"

  test_version
  test_init
  test_init_idempotent
  test_add_remove
  test_basic_branch_switch
  test_multiple_tracked_dirs
  test_empty_dir_on_initial_branch
  test_three_branches
  test_nested_branch_name
  test_manual_save_restore
  test_clean_branch
  test_clean_all
  test_deinit
  test_hook_chaining
  test_status
  test_list
  test_gitignore_update
  test_subdirectory_content
  test_git_switch
  test_not_a_repo

  # ─── Summary ─────────────────────────────────────────────
  echo ""
  echo -e "${BOLD}${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
  if [[ $FAIL -eq 0 ]]; then
    echo -e "  ${GREEN}${BOLD}All $TOTAL tests passed!${RESET}"
  else
    echo -e "  ${RED}${BOLD}$FAIL/$TOTAL tests failed${RESET}"
  fi
  echo -e "${BOLD}${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
  echo ""

  # Cleanup
  rm -rf "$TEST_DIR"

  [[ $FAIL -eq 0 ]] && exit 0 || exit 1
}

main "$@"
