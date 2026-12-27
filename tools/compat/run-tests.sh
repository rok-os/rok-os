#!/usr/bin/env bash
# Level-1 Windows compatibility test (TEST VM only): for each row of installers.tsv (resolve.py),
# download the official installer, install it silently with rok-run (the same path as a
# double-click: sandbox, virus check, shared Windows folder), then start the Start-menu entry it
# created, wait, take a screenshot and check that the program is still running.
# No keyboard/mouse input is injected: silent switches only.
# Run as the desktop user inside the Plasma session environment:
#   . /tmp/fullenv.sh; bash run-tests.sh installers.tsv
# Output: ~/compat-results/results.tsv + one PNG per app.
set -uo pipefail
TSV=$1
OUT=${HOME}/compat-results
DL=${HOME}/Downloads/compat
MENU=${XDG_DATA_HOME:-${HOME}/.local/share}/applications/rok-windows
mkdir -p "${OUT}" "${DL}" "${MENU}"
# Keep the screen on, or every screenshot is black (power saving turns the display off).
kde-inhibit --power --screenSaver sleep 86400 >/dev/null 2>&1 &
[[ -f "${OUT}/results.tsv" ]] || printf 'app\tversion\tinstall\tmenu_entries\trunning\tseconds\n' >"${OUT}/results.tsv"

while IFS= read -r line; do
    # Tabs are whitespace for `read`, so an empty switch column (Discord) would shift the URL left;
    # split on a non-whitespace separator instead.
    IFS=$'\x1f' read -r app ver type sw url <<<"${line//$'\t'/$'\x1f'}"
    [[ -z "${app}" || "${ver}" == "?" ]] && continue
    grep -q "^${app}	" "${OUT}/results.tsv" && continue   # already done (resume)
    echo "=== ${app} ${ver} (${type})"
    t0=$(date +%s)
    f=${DL}/${app}.${type/wix/msi}
    [[ "${type}" == burn || "${type}" == inno || "${type}" == nullsoft || "${type}" == exe ]] && f=${DL}/${app}.exe
    [[ "${type}" == zip ]] && f=${DL}/${app}.zip
    curl -fsSL --retry 3 -o "${f}" "${url}" || { printf '%s\t%s\tdownload-failed\t0\tno\t0\n' "${app}" "${ver}" >>"${OUT}/results.tsv"; continue; }
    if [[ "${type}" == zip ]]; then
        rm -rf "${DL}/${app}.d"; mkdir -p "${DL}/${app}.d"; bsdtar -xf "${f}" -C "${DL}/${app}.d" 2>/dev/null || unzip -q "${f}" -d "${DL}/${app}.d"
        f=$(find "${DL}/${app}.d" -iname '*.exe' | head -1)
    fi
    before=$(ls "${MENU}" 2>/dev/null | sort)
    eval "args=(${sw})"
    ROK_RUN_RC=1 timeout 900 rok-run "${f}" "${args[@]}" </dev/null >>"${OUT}/install.log" 2>&1
    rc=$?
    # Some installers start a second process and return at once: give them time to finish.
    for _ in $(seq 1 30); do pgrep -u "$(id -u)" -f -i '(msiexec|setup|install)[^/ ]*.exe' >/dev/null || break; sleep 5; done
    rok-run --import-shortcuts >/dev/null 2>&1
    new=$(comm -13 <(echo "${before}") <(ls "${MENU}" 2>/dev/null | sort) | grep -v -i -E 'uninstall|remove|readme|help|manual|website|license|release|changes|faq|documentation' )
    n=$(grep -c . <<<"${new}")
    running=no
    if [[ "${n}" -gt 0 ]]; then
        entry=$(head -1 <<<"${new}")
        cmd=$(grep -m1 '^Exec=' "${MENU}/${entry}" | cut -d= -f2-)
        echo "    start: ${entry}"
        setsid bash -c "${cmd}" </dev/null >>"${OUT}/run.log" 2>&1 &
        sleep 45
        kscreen-doctor --dpms on >/dev/null 2>&1; sleep 2
        spectacle -b -n -f -o "${OUT}/${app}.png" >/dev/null 2>&1; sleep 3
        exe=$(grep -m1 -o -i '[^/\\]*\.\(exe\|lnk\)' "${MENU}/${entry}" | head -1 | sed 's/\.lnk$//I')
        pgrep -u "$(id -u)" -f -i "${exe%.exe}" >/dev/null && running=yes
        pkill -u "$(id -u)" -f -i "${exe%.exe}" 2>/dev/null; sleep 3
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "${app}" "${ver}" "rc=${rc}" "${n}" "${running}" "$(( $(date +%s) - t0 ))" >>"${OUT}/results.tsv"
done <"${TSV}"
echo ALL_DONE
