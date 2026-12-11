#!/bin/bash
# Re-sync this mirror from sigstore/root-signing + the Sigstore TUF CDN.
# Safe to run repeatedly. Run at least every 5 days: timestamp.json expires weekly.
set -euo pipefail
cd "$(dirname "$0")"
BASE="https://raw.githubusercontent.com/sigstore/root-signing/main"
CDN="https://tuf-repo-cdn.sigstore.dev"

# Base metadata + targets
for f in root.json timestamp.json snapshot.json targets.json; do
  curl -fsSL --max-time 60 "$BASE/metadata/$f" -o "$f"
done
mkdir -p targets
for f in artifact.pub ctfe.pub ctfe_2022.pub fulcio.crt.pem fulcio_intermediate_v1.crt.pem fulcio_v1.crt.pem rekor.pub signing_config.json signing_config.v0.2.json signing_config_rekor_v2.v0.2.json trusted_root.json; do
  curl -fsSL --max-time 60 "$BASE/targets/$f" -o "targets/$f"
done

# Versioned roots 1..N (N = current root version)
ROOT_VER=$(python3 -c "import json; print(json.load(open('root.json'))['signed']['version'])")
for n in $(seq 1 "$ROOT_VER"); do
  curl -fsSL --max-time 60 "$BASE/metadata/root_history/$n.root.json" -o "$n.root.json"
done

# Consistent-snapshot files (versions read from timestamp/snapshot metadata)
rm -f [0-9]*.snapshot.json [0-9]*.targets.json
SNAP_VER=$(python3 -c "import json; print(json.load(open('timestamp.json'))['signed']['meta']['snapshot.json']['version'])")
curl -fsSL --max-time 60 "$CDN/$SNAP_VER.snapshot.json" -o "$SNAP_VER.snapshot.json"
TGT_VER=$(python3 -c "import json; print(json.load(open('snapshot.json'))['signed']['meta']['targets.json']['version'])")
curl -fsSL --max-time 60 "$CDN/$TGT_VER.targets.json" -o "$TGT_VER.targets.json"

# Hash-prefixed trusted_root.json (cosign v2 fetches it by sha256)
rm -f targets/[0-9a-f]*.trusted_root.json
TR_HASH=$(python3 -c "import json; print(json.load(open('targets.json'))['signed']['targets']['trusted_root.json']['hashes']['sha256'])")
curl -fsSL --max-time 60 "$CDN/targets/$TR_HASH.trusted_root.json" -o "targets/$TR_HASH.trusted_root.json"

git add -A
if git diff --cached --quiet; then
  echo "mirror already up to date"
else
  git -c user.name=hadi -c user.email=hazard7546@gmail.com commit -m "sync TUF roots from sigstore/root-signing"
  git push origin main
fi
