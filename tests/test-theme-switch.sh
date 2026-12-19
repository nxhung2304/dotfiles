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

orca_plugin_dir=$(HOME=$work_dir "$repo_dir/scripts/theme-switch" --orca-plugin)
check "orca plugin manifest written" "file" "$(describe_path "$orca_plugin_dir/orca-plugin.json")"
check "orca plugin lists every theme" "$(ls "$repo_dir/themes" | wc -l | tr -d ' ')" "$(jq '.contributes.themes | length' "$orca_plugin_dir/orca-plugin.json")"
check "orca terminal background from ghostty theme" "#2e3440" "$(jq -r '.terminal.background' "$orca_plugin_dir/terminal/nord.json")"
check "orca terminal has 16 palette colors plus 3 base colors" "19" "$(jq '.terminal | length' "$orca_plugin_dir/terminal/nord.json")"
check "orca app theme accent from ghostty blue" "#81a1c1" "$(jq -r '.tokens["--primary"]' "$orca_plugin_dir/themes/nord.json")"
check "orca dark theme base" "dark" "$(jq -r '.base' "$orca_plugin_dir/themes/nord.json")"
check "orca plugin runs a worker" "trusted-worker" "$(jq -r '.execution' "$orca_plugin_dir/orca-plugin.json")"
check "orca plugin may change the appearance" "appearance:write" "$(jq -r '.capabilities[0].kind' "$orca_plugin_dir/orca-plugin.json")"
check "orca plugin worker file written" "file" "$(describe_path "$orca_plugin_dir/worker.mjs")"
check "orca plugin status bar item keeps the worker running" "apply-theme" "$(jq -r '.contributes.statusBarItems[0].command' "$orca_plugin_dir/orca-plugin.json")"
check "orca plugin declares the status bar command" "apply-theme" "$(jq -r '.contributes.commands[0].id' "$orca_plugin_dir/orca-plugin.json")"
check "orca app theme tab bar from ghostty background" "#2e3440" "$(jq -r '.tokens["--tab-bar"]' "$orca_plugin_dir/themes/nord.json")"
check "orca app theme worktree sidebar from ghostty background" "#2e3440" "$(jq -r '.tokens["--worktree-sidebar"]' "$orca_plugin_dir/themes/nord.json")"
check "orca app theme only uses public tokens" "0" "$(jq -r '.tokens | keys[]' "$orca_plugin_dir/themes/nord.json" | grep -cE '^--(chrome|surface|tab)$' || true)"
check "orca app theme active tab from ghostty selection" "#434c5e" "$(jq -r '.tokens["--tab-active"]' "$orca_plugin_dir/themes/nord.json")"

finish_tests
