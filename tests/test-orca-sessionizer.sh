#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT
mkdir -p "$work_dir/bin" "$work_dir/home" "$work_dir/open-project" "$work_dir/new-project"

cat >"$work_dir/bin/orca" <<EOF
#!/usr/bin/env bash
echo "\$@" >>"$work_dir/orca-calls"
if [[ "\$1 \$2" == "worktree list" ]]; then
    echo '{"result":{"worktrees":[{"path":"$work_dir/open-project","displayName":"main","isArchived":false},{"path":"$work_dir/archived","displayName":"old","isArchived":true}]}}'
fi
EOF
printf '#!/usr/bin/env bash\nexit 0\n' >"$work_dir/bin/zoxide"
chmod +x "$work_dir/bin/orca" "$work_dir/bin/zoxide"

orca_calls_after_opening() {
    rm -f "$work_dir/orca-calls"
    PATH="$work_dir/bin:$PATH" HOME="$work_dir/home" bash "$repo_dir/scripts/orca-sessionizer" "$1"
    grep -v '^worktree list' "$work_dir/orca-calls" | tr '\n' ';'
}

check "open project is only activated" "worktree activate --worktree path:$work_dir/open-project;" \
    "$(orca_calls_after_opening "$work_dir/open-project")"
check "unknown project is added then activated" \
    "repo add --path $work_dir/new-project;worktree activate --worktree path:$work_dir/new-project;" \
    "$(orca_calls_after_opening "$work_dir/new-project")"

mkdir -p "$work_dir/home/Dev/personal" "$work_dir/home/Dev/rights"
list_output=$(PATH="$work_dir/bin:$PATH" HOME="$work_dir/home" bash "$repo_dir/scripts/orca-sessionizer" --list)
check "list shows the open worktree with its path" "$(printf '●  open-project (main)\t%s' "$work_dir/open-project")" "$list_output"

finish_tests
