#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT
mkdir -p "$work_dir/bin"

cat >"$work_dir/bin/orca" <<'STUB'
#!/usr/bin/env bash
case "$1 $2" in
    "terminal list")
        echo '{"result":{"terminals":[
            {"handle":"term_own","worktreePath":"/w/own","title":"own","preview":"own"},
            {"handle":"term_other","worktreePath":"/w/other","title":"other","preview":"other"}]}}'
        ;;
    "terminal read")
        if [[ $4 == term_other ]]; then
            echo '{"result":{"terminal":{"tail":["line from other terminal"]}}}'
        else
            echo '{"result":{"terminal":{"tail":["line from own terminal"]}}}'
        fi
        ;;
esac
STUB
cat >"$work_dir/bin/herdr" <<'STUB'
#!/usr/bin/env bash
[[ "$1 $2" == "pane read" ]] && echo "line from herdr pane"
STUB
printf '#!/usr/bin/env bash\nhead -1\n' >"$work_dir/bin/fzf"
printf '#!/usr/bin/env bash\ncat >"$COPIED_FILE"\n' >"$work_dir/bin/pbcopy"
chmod +x "$work_dir/bin/orca" "$work_dir/bin/herdr" "$work_dir/bin/fzf" "$work_dir/bin/pbcopy"

search_logs() {
    PATH="$work_dir/bin:$PATH" COPIED_FILE="$work_dir/copied" ORCA_CLI_COMMAND="$work_dir/bin/orca" \
        bash "$repo_dir/scripts/herdr/log-search" >/dev/null 2>&1 </dev/null
    tr -d '\n' <"$work_dir/copied"
}

check "orca picks another terminal and copies its line" "line from other terminal" \
    "$(ORCA_TERMINAL_HANDLE=term_own search_logs)"
check "herdr pane is read when run from a herdr popup" "line from herdr pane" \
    "$(ORCA_TERMINAL_HANDLE=term_own HERDR_ACTIVE_PANE_ID=p1 HERDR_PANE_ID=p1 search_logs)"
check "herdr pane is read outside orca" "line from herdr pane" \
    "$(HERDR_PANE_ID=p1 search_logs)"

finish_tests
