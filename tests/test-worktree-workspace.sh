#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT
work_dir=$(cd "$work_dir" && pwd -P)

repo_copy="$work_dir/repo"
stub_bin="$work_dir/bin"
calls_file="$work_dir/calls"
mkdir -p "$stub_bin"
copy_repo_to "$repo_copy" 2>/dev/null
sed -i.bak '/^export PATH=/d' "$repo_copy/scripts/herdr/worktree-workspace"

cat >"$stub_bin/herdr" <<STUB
#!/usr/bin/env bash
case "\$1 \$2" in
    "pane list") echo '{"result":{"panes":[]}}' ;;
    "worktree open") echo "herdr \$*" >>"$calls_file"; echo '{"result":{"root_pane":{"pane_id":"w1:p1"}}}' ;;
esac
STUB
chmod +x "$stub_bin/herdr"

git_quiet() { git -c user.name=test -c user.email=test@example.com "$@" >/dev/null 2>&1; }

main_repo="$work_dir/app"
mkdir -p "$main_repo"
git_quiet -C "$main_repo" init -b develop
git_quiet -C "$main_repo" commit --allow-empty -m init
git_quiet -C "$main_repo" worktree add -b feature/login "$work_dir/app.feature-login"
git_quiet -C "$main_repo" worktree add --detach "$work_dir/app.detached"

open_label() {
    : >"$calls_file"
    PATH="$stub_bin:$PATH" HERDR_ENV=1 "$repo_copy/scripts/herdr/worktree-workspace" open "$1"
    sed -n 's/.*--label \(.*\) --focus$/\1/p' "$calls_file"
}

echo "worktree-workspace"

check "labels a worktree workspace with its branch name" \
    "feature/login" "$(open_label "$work_dir/app.feature-login")"

check "labels a detached worktree with its directory name minus the repo prefix" \
    "detached" "$(open_label "$work_dir/app.detached")"

finish_tests
