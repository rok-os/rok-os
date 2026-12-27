#!/usr/bin/env bash
# Runs every numbered step in build_files/ in order. Each step is idempotent and uses strict mode.
set -euo pipefail

CTX=/ctx
export CTX
# shellcheck source=build_files/branding.env
source "${CTX}/build_files/branding.env"
export OS_NAME OS_ID_SLUG OS_VENDOR HOME_URL SUPPORT_URL BUG_REPORT_URL DOCUMENTATION_URL

for step in "${CTX}"/build_files/[0-9][0-9]-*.sh; do
    echo "::group::${step##*/}"
    bash "${step}"
    echo "::endgroup::"
done
