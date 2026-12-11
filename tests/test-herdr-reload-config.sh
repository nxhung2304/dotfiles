#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT
work_dir=$(cd "$work_dir" && pwd -P)

repo_copy="$work_dir/repo"
stub_bin="$work_dir/bin"
state_home="$work_dir/state"
calls_file="$work_dir/calls"
mkdir -p "$stub_bin" "$state_home/theme"
copy_repo_to "$repo_copy" 2>/dev/null

cat >"$repo_copy/scripts/theme-switch" <<STUB
#!/usr/bin/env bash
echo "theme-switch \$*" >>"$calls_file"
STUB

cat >"$stub_bin/herdr" <<STUB
#!/usr/bin/env bash
echo "herdr \$*" >>"$calls_file"
STUB

chmod +x "$repo_copy/scripts/theme-switch" "$stub_bin/herdr"

run_reload() {
    : >"$calls_file"
    XDG_STATE_HOME=$state_home HERDR_BIN_PATH="$stub_bin/herdr" "$repo_copy/scripts/herdr/reload-config"
    cat "$calls_file"
}

echo "reload-config"

check "reloads herdr only when no theme is stored" \
    "herdr server reload-config" "$(run_reload)"

echo gruvbox >"$state_home/theme/current"
check "re-applies the stored theme" \
    "theme-switch gruvbox" "$(run_reload)"

finish_tests
