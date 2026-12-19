#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cleanup_script="$repo_dir/scripts/herdr/clean-merged-worktrees"
work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT
home_dir="$work_dir/home"
stub_bin="$work_dir/bin"
origin_dir="$work_dir/origin.git"
main_dir="$work_dir/app"
merged_prs_file="$work_dir/merged-prs.tsv"

mkdir -p "$home_dir/dotfiles/scripts/herdr" "$stub_bin"
printf '#!/usr/bin/env bash\nexit 0\n' >"$home_dir/dotfiles/scripts/herdr/worktree-workspace"
chmod +x "$home_dir/dotfiles/scripts/herdr/worktree-workspace"
printf '#!/usr/bin/env bash\ncat "%s"\n' "$merged_prs_file" >"$stub_bin/gh"
chmod +x "$stub_bin/gh"

git_in() {
    local path=$1
    shift
    git -C "$path" -c user.name=test -c user.email=test@example.com "$@"
}

git init -q --bare -b develop "$origin_dir"
git clone -q "$origin_dir" "$main_dir" 2>/dev/null
git_in "$main_dir" checkout -q -b develop
printf 'tweak\n' >"$main_dir/Makefile"
printf 'Makefile\n' >"$main_dir/.worktree-local-tweaks"
git_in "$main_dir" add -A
git_in "$main_dir" commit -q -m init
git_in "$main_dir" push -q origin develop

add_branch_worktree() {
    local name=$1
    git_in "$main_dir" worktree add -q -b "feature/$name" "$work_dir/app.$name" develop
    printf '%s\n' "$name" >"$work_dir/app.$name/$name.txt"
    git_in "$work_dir/app.$name" add -A
    git_in "$work_dir/app.$name" commit -q -m "$name"
}

add_branch_worktree tweaked
add_branch_worktree dirty
add_branch_worktree open
add_branch_worktree untouched

printf 'local run tweak\n' >"$work_dir/app.tweaked/Makefile"
printf 'real work\n' >"$work_dir/app.dirty/unsaved.txt"

tip_of() { git_in "$main_dir" rev-parse "feature/$1"; }
printf 'feature/tweaked\t%s\nfeature/dirty\t%s\nfeature/untouched\t%s\n' \
    "$(tip_of tweaked)" "$(tip_of dirty)" "$(tip_of untouched)" >"$merged_prs_file"

other_clone="$work_dir/other"
git clone -q "$origin_dir" "$other_clone" 2>/dev/null
git_in "$other_clone" checkout -q develop
printf 'new\n' >"$other_clone/new-on-develop.txt"
git_in "$other_clone" add -A
git_in "$other_clone" commit -q -m "new on develop"
git_in "$other_clone" push -q origin develop

(cd "$main_dir" && HOME="$home_dir" PATH="$stub_bin:$PATH" XDG_STATE_HOME="$work_dir/state" bash "$cleanup_script")

echo "clean-merged-worktrees"
check "removes a merged worktree whose only change is a local tweak" "missing" "$(describe_path "$work_dir/app.tweaked")"
check "removes a merged worktree with no change" "missing" "$(describe_path "$work_dir/app.untouched")"
check "keeps a merged worktree with real uncommitted work" "dir" "$(describe_path "$work_dir/app.dirty")"
check "keeps a worktree whose PR is not merged" "dir" "$(describe_path "$work_dir/app.open")"
check "deletes the local branch of a removed worktree" "" "$(git_in "$main_dir" branch --list feature/tweaked)"
check "keeps the local branch of a kept worktree" "1" "$(git_in "$main_dir" branch --list feature/dirty | wc -l | tr -d ' ')"
check "pulls the new default branch commit into the main checkout" "file" "$(describe_path "$main_dir/new-on-develop.txt")"

add_branch_worktree orcaopen
add_branch_worktree orcafailing
printf 'feature/orcaopen\t%s\nfeature/orcafailing\t%s\n' "$(tip_of orcaopen)" "$(tip_of orcafailing)" >"$merged_prs_file"
printf '#!/usr/bin/env bash\necho "{\\"result\\":{\\"terminals\\":[{\\"worktreePath\\":\\"$ORCA_OPEN_PATH\\"}]}}"\n' >"$stub_bin/orca"
chmod +x "$stub_bin/orca"
(cd "$main_dir" && HOME="$home_dir" PATH="$stub_bin:$PATH" XDG_STATE_HOME="$work_dir/state" \
    ORCA_TERMINAL_HANDLE=term_own ORCA_OPEN_PATH="$(cd -P "$work_dir/app.orcaopen" && pwd)" bash "$cleanup_script")
check "keeps a merged worktree that has an orca terminal open" "dir" "$(describe_path "$work_dir/app.orcaopen")"
check "removes a merged worktree with no orca terminal" "missing" "$(describe_path "$work_dir/app.orcafailing")"

add_branch_worktree orcaunreadable
printf 'feature/orcaunreadable\t%s\n' "$(tip_of orcaunreadable)" >"$merged_prs_file"
printf '#!/usr/bin/env bash\nexit 1\n' >"$stub_bin/orca"
(cd "$main_dir" && HOME="$home_dir" PATH="$stub_bin:$PATH" XDG_STATE_HOME="$work_dir/state" \
    ORCA_TERMINAL_HANDLE=term_own bash "$cleanup_script")
check "keeps a merged worktree when the orca terminal list cannot be read" "dir" "$(describe_path "$work_dir/app.orcaunreadable")"

finish_tests
