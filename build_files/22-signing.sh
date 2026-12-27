#!/usr/bin/env bash
# Updates are accepted only when signed with the ROK OS key (cosign.pub in the repo root;
# the private key exists only in the GitHub Actions secret SIGNING_SECRET).
# Bazzite's equivalent: its policy entry for ghcr.io/ublue-os (keys in /etc/pki/containers).
set -euo pipefail

: "${IMAGE_VENDOR:?}"
PUB="${CTX:-/ctx}/cosign.pub"
[[ -s "${PUB}" ]] || { echo "22-signing: ${PUB} missing" >&2; exit 1; }

install -Dm644 "${PUB}" "/etc/pki/containers/${IMAGE_VENDOR}.pub"

# Add our registry to Bazzite's policy (keeps every entry Bazzite ships).
python3 - "${IMAGE_VENDOR}" <<'EOF'
import json, sys
vendor = sys.argv[1]
path = "/etc/containers/policy.json"
with open(path) as f:
    policy = json.load(f)
policy["transports"]["docker"][f"ghcr.io/{vendor}"] = [{
    "type": "sigstoreSigned",
    "keyPaths": [f"/etc/pki/containers/{vendor}.pub"],
    "signedIdentity": {"type": "matchRepository"},
}]
with open(path, "w") as f:
    json.dump(policy, f, indent=4)
    f.write("\n")
EOF

# Signatures are stored next to the image on ghcr.io (cosign's format).
cat >"/etc/containers/registries.d/${IMAGE_VENDOR}.yaml" <<EOF
docker:
  ghcr.io/${IMAGE_VENDOR}:
    use-sigstore-attachments: true
EOF
