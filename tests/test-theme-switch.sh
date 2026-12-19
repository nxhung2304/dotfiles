#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT

(
    export HOME=$work_dir
    unset XDG_STATE_HOME XDG_DATA_HOME
    "$repo_dir/scripts/theme-switch" nord >/dev/null 2>&1
)

wezterm_theme_file="$work_dir/.local/state/theme/wezterm.lua"
check "wezterm theme file written" "file" "$(describe_path "$wezterm_theme_file")"
check "wezterm background from ghostty theme" "    background = \"#2e3440\"," "$(grep '^    background' "$wezterm_theme_file")"
check "wezterm selection from ghostty theme" "    selection_bg = \"#434c5e\"," "$(grep '^    selection_bg' "$wezterm_theme_file")"
check "wezterm has 8 ansi colors" "8" "$(grep '^    ansi' "$wezterm_theme_file" | grep -o '"#' | wc -l | tr -d ' ')"
check "wezterm has 8 bright colors" "8" "$(grep '^    brights' "$wezterm_theme_file" | grep -o '"#' | wc -l | tr -d ' ')"

finish_tests
