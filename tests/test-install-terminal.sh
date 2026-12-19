#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT
mkdir -p "$work_dir/bin"

cat >"$work_dir/bin/brew" <<EOF
#!/usr/bin/env bash
case "\$1" in
    list) [ -f "$work_dir/\${!#}-installed" ] ;;
    uninstall) rm -f "$work_dir/\${!#}-installed" ;;
    install) touch "$work_dir/\${!#}-installed" ;;
esac
EOF
chmod +x "$work_dir/bin/brew"

remove_leftovers() {
    local home_dir=$1 answers=$2
    (
        export HOME=$home_dir PATH="$work_dir/bin:$PATH"
        source "$repo_dir/scripts/install/common.sh"
        source "$repo_dir/scripts/install/terminal.sh"
        printf '%b' "$answers" | remove_tmux_leftovers >/dev/null 2>&1
    )
}

home_dir="$work_dir/home"
mkdir -p "$home_dir/.config" "$home_dir/.local/bin/scripts" "$home_dir/.tmux/plugins"
ln -s /nowhere "$home_dir/.config/tmux"
ln -s /nowhere "$home_dir/.local/bin/scripts/tmux-sessionizer"
touch "$work_dir/tmux-installed"

remove_leftovers "$home_dir" 'y\ny\n'
check "old tmux config link removed" "missing" "$(describe_path "$home_dir/.config/tmux")"
check "old sessionizer link removed" "missing" "$(describe_path "$home_dir/.local/bin/scripts/tmux-sessionizer")"
check "tmux plugins folder removed after yes" "missing" "$(describe_path "$home_dir/.tmux")"
check "tmux uninstalled after yes" "missing" "$(describe_path "$work_dir/tmux-installed")"

kept_home="$work_dir/kept-home"
mkdir -p "$kept_home/.config/tmux" "$kept_home/.tmux"
touch "$work_dir/tmux-installed"
remove_leftovers "$kept_home" 'n\nn\n'
check "real tmux config folder kept" "dir" "$(describe_path "$kept_home/.config/tmux")"
check "tmux plugins folder kept after no" "dir" "$(describe_path "$kept_home/.tmux")"
check "tmux kept after no" "file" "$(describe_path "$work_dir/tmux-installed")"

remove_old_terminals() {
    local home_dir=$1 answers=$2
    (
        export HOME=$home_dir PATH="$work_dir/bin:$PATH"
        source "$repo_dir/scripts/install/common.sh"
        source "$repo_dir/scripts/install/terminal.sh"
        printf '%b' "$answers" | remove_old_terminal_leftovers >/dev/null 2>&1
    )
}

terminal_home="$work_dir/terminal-home"
mkdir -p "$terminal_home/.config"
ln -s /nowhere "$terminal_home/.config/wezterm"
ln -s /nowhere "$terminal_home/.config/alacritty"
touch "$work_dir/wezterm-installed"
remove_old_terminals "$terminal_home" ''
check "wezterm config link kept" "link" "$(describe_path "$terminal_home/.config/wezterm")"
check "old alacritty config link removed" "missing" "$(describe_path "$terminal_home/.config/alacritty")"
check "wezterm kept installed" "file" "$(describe_path "$work_dir/wezterm-installed")"

run_install_wezterm() {
    (
        export HOME=$work_dir/home PATH="$work_dir/bin:$PATH"
        source "$repo_dir/scripts/install/common.sh"
        source "$repo_dir/scripts/install/terminal.sh"
        install_wezterm >/dev/null 2>&1
    )
}

rm -f "$work_dir/wezterm-installed"
run_install_wezterm
check "wezterm installed when missing" "file" "$(describe_path "$work_dir/wezterm-installed")"

finish_tests
