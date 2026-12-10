#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOP="${REPO_DIR}/hop"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

STUB_BIN="${TMP_DIR}/bin"
PROJECT_DIR="${TMP_DIR}/project"
mkdir -p "$STUB_BIN" "$PROJECT_DIR"

# Create deterministic stub binaries for agy and claude
cat > "${STUB_BIN}/agy" <<'EOF'
#!/usr/bin/env bash
if [[ "${1:-}" == "-p" ]]; then
  cat <<'SUMMARY'
## Task
Implementing Antigravity CLI support in agent-hop.

## Done
- Added detect_agents, query_agy_for_handoff, and launch_agy in hop.

## Next
- Run automated tests and verify README documentation.
SUMMARY
  exit 0
fi
echo "stub agy interactive launched: $*"
EOF

cat > "${STUB_BIN}/claude" <<'EOF'
#!/usr/bin/env bash
echo "stub claude invoked: $*"
EOF

chmod +x "${STUB_BIN}/agy" "${STUB_BIN}/claude"

# Initialize isolated git project
git -C "$PROJECT_DIR" init -q
git -C "$PROJECT_DIR" config user.name "agent-hop test"
git -C "$PROJECT_DIR" config user.email "test@example.com"
echo "initial content" > "${PROJECT_DIR}/app.txt"
git -C "$PROJECT_DIR" add app.txt
git -C "$PROJECT_DIR" commit -q -m "Initial commit"
echo "work in progress" >> "${PROJECT_DIR}/app.txt"
echo "untracked note" > "${PROJECT_DIR}/todo.txt"

TEST_PATH="${STUB_BIN}:${PATH}"

PASS_COUNT=0
FAIL_COUNT=0

pass() {
  echo "PASS: $1"
  PASS_COUNT=$((PASS_COUNT + 1))
}

fail() {
  echo "FAIL: $1" >&2
  FAIL_COUNT=$((FAIL_COUNT + 1))
}

assert_contains() {
  local haystack="$1"
  local needle="$2"
  local label="$3"
  if [[ "$haystack" == *"$needle"* ]]; then
    pass "$label"
  else
    fail "$label (expected output to contain: ${needle})"
    echo "--- actual output ---" >&2
    echo "$haystack" >&2
    echo "---------------------" >&2
  fi
}

# 1. bash -n syntax check
if bash -n "$HOP" && bash -n "$0"; then
  pass "bash -n syntax check (hop and test.sh)"
else
  fail "bash -n syntax check"
fi

# 2. detect_agents reports missing agy when absent from PATH
NO_AGY_PATH=""
IFS=':' read -ra path_dirs <<< "$PATH"
for d in "${path_dirs[@]}"; do
  if [[ -n "$d" && ! -x "${d}/agy" ]]; then
    NO_AGY_PATH="${NO_AGY_PATH:+${NO_AGY_PATH}:}${d}"
  fi
done

set +e
missing_out=$(PATH="$NO_AGY_PATH" "$HOP" to agy --dry-run --no-ask --dir "$PROJECT_DIR" 2>&1)
missing_rc=$?
set -e
if [[ $missing_rc -ne 0 && "$missing_out" == *"agy not found"* ]]; then
  pass "detect_agents detects missing agy (exits nonzero with 'agy not found')"
else
  fail "detect_agents missing agy check (rc=${missing_rc}, output=${missing_out})"
fi

# 3. Dry-run handoff for agy
rm -f "${PROJECT_DIR}/HANDOFF.md"
agy_dry_out=$(PATH="$TEST_PATH" "$HOP" to agy --dry-run --no-ask --dir "$PROJECT_DIR" 2>&1)
assert_contains "$agy_dry_out" "[dry-run] Would run: agy" "hop to agy --dry-run prints launch command"
if [[ -f "${PROJECT_DIR}/HANDOFF.md" ]]; then
  pass "hop to agy --dry-run creates HANDOFF.md"
else
  fail "hop to agy --dry-run did not create HANDOFF.md"
fi

# 4. Dry-run handoff for antigravity alias
rm -f "${PROJECT_DIR}/HANDOFF.md"
antigravity_dry_out=$(PATH="$TEST_PATH" "$HOP" to antigravity --dry-run --no-ask --dir "$PROJECT_DIR" 2>&1)
assert_contains "$antigravity_dry_out" "[dry-run] Would run: agy" "hop to antigravity --dry-run resolves alias to agy"

# 5. --no-launch for agy
rm -f "${PROJECT_DIR}/HANDOFF.md"
no_launch_out=$(PATH="$TEST_PATH" "$HOP" to agy --no-launch --no-ask --dir "$PROJECT_DIR" 2>&1)
if [[ -f "${PROJECT_DIR}/HANDOFF.md" && "$no_launch_out" != *"Launching Antigravity"* && "$no_launch_out" != *"[dry-run] Would run:"* ]]; then
  pass "hop to agy --no-launch writes HANDOFF.md without launching"
else
  fail "hop to agy --no-launch unexpected result (output=${no_launch_out})"
fi

# 6. Dry-run handoff for claude
rm -f "${PROJECT_DIR}/HANDOFF.md"
claude_dry_out=$(PATH="$TEST_PATH" "$HOP" to claude --dry-run --no-ask --dir "$PROJECT_DIR" 2>&1)
assert_contains "$claude_dry_out" "[dry-run] Would run: claude" "hop to claude --dry-run prints launch command"

# 7. capture agy --no-ask writes HANDOFF.md with git state
rm -f "${PROJECT_DIR}/HANDOFF.md"
capture_no_ask_out=$(PATH="$TEST_PATH" "$HOP" capture agy --no-ask --dir "$PROJECT_DIR" 2>&1)
if [[ -s "${PROJECT_DIR}/HANDOFF.md" ]]; then
  handoff_contents="$(cat "${PROJECT_DIR}/HANDOFF.md")"
  assert_contains "$handoff_contents" "# Agent Handoff" "hop capture agy --no-ask writes header to HANDOFF.md"
  assert_contains "$handoff_contents" "agy (session ended; git-state fallback" "hop capture agy --no-ask records agy git-state fallback"
  assert_contains "$handoff_contents" "## Git status" "hop capture agy --no-ask includes Git status section"
else
  fail "hop capture agy --no-ask did not write non-empty HANDOFF.md (output=${capture_no_ask_out})"
fi

# 8. capture agy (ask mode via stub agy -p) writes agent summary to HANDOFF.md
rm -f "${PROJECT_DIR}/HANDOFF.md"
capture_ask_out=$(PATH="$TEST_PATH" "$HOP" capture agy --dir "$PROJECT_DIR" 2>&1)
if [[ -s "${PROJECT_DIR}/HANDOFF.md" ]]; then
  handoff_ask_contents="$(cat "${PROJECT_DIR}/HANDOFF.md")"
  assert_contains "$handoff_ask_contents" "## Summary (written by agy)" "hop capture agy queries agy -p and writes summary"
else
  fail "hop capture agy did not write non-empty HANDOFF.md (output=${capture_ask_out})"
fi

# 9. Invalid agent exits nonzero
set +e
invalid_out=$(PATH="$TEST_PATH" "$HOP" to bogus-agent --dry-run --no-ask --dir "$PROJECT_DIR" 2>&1)
invalid_rc=$?
set -e
if [[ $invalid_rc -ne 0 && "$invalid_out" == *"Unknown agent: bogus-agent"* ]]; then
  pass "invalid agent exits nonzero (${invalid_rc}) with Unknown agent error"
else
  fail "invalid agent check failed (rc=${invalid_rc}, output=${invalid_out})"
fi

echo ""
echo "Summary: ${PASS_COUNT} passed, ${FAIL_COUNT} failed"
[[ $FAIL_COUNT -eq 0 ]]
