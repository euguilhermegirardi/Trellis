#!/usr/bin/env bash
# The pre-commit dispatcher runs project checks from .githooks/pre-commit.d/ in name order.
set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

stage() { printf '%s\n' "${2:-x}" > "$REPO/$1"; git -C "$REPO" add "$1"; }
check() { mkdir -p "$REPO/.githooks/pre-commit.d"; printf '#!/usr/bin/env bash\n%s\n' "$2" > "$REPO/.githooks/pre-commit.d/$1"; chmod +x "$REPO/.githooks/pre-commit.d/$1"; }

echo "pre-commit-extension"

new_repo; stage a.txt
expect_exit 0 "no pre-commit.d directory: commit passes" git -C "$REPO" commit -q -m one

new_repo; stage a.txt; check 10-ok 'exit 0'
expect_exit 0 "a passing project check lets the commit through" git -C "$REPO" commit -q -m one

new_repo; stage a.txt; check 10-fail 'echo "project check failed" >&2; exit 1'
expect_exit 1 "a failing project check blocks the commit" git -C "$REPO" commit -q -m one
expect_output "the check's message reaches the user" "project check failed"

new_repo; stage a.txt; check 10-first 'echo first >> "$(git rev-parse --show-toplevel)/order.txt"'; check 20-second 'echo second >> "$(git rev-parse --show-toplevel)/order.txt"'
git -C "$REPO" commit -q -m one
OUT="$(tr '\n' ' ' < "$REPO/order.txt")"
expect_output "checks run in name order" "^first second $"

new_repo; stage a.txt; check 10-fail 'exit 1'; chmod -x "$REPO/.githooks/pre-commit.d/10-fail"
expect_exit 0 "a non-executable file is ignored" git -C "$REPO" commit -q -m one

new_repo; stage a.txt; check 10-fail 'exit 1'
printf 'k = "%s"\n' "AK""IA""ABCDEFGHIJKLMNOP" > "$REPO/s.txt"; git -C "$REPO" add s.txt; rm "$REPO/.githooks/pre-commit.d/10-fail"; check 20-ok 'exit 0'
expect_exit 1 "core checks still run before project checks" git -C "$REPO" commit -q -m one

summary
