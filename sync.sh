#!/bin/bash
# Re-sync this mirror from sigstore/root-signing. Safe to run repeatedly.
set -euo pipefail
cd "$(dirname "$0")"
BASE="https://raw.githubusercontent.com/sigstore/root-signing/main"
for f in root.json timestamp.json snapshot.json targets.json; do
  curl -fsSL --max-time 60 "$BASE/metadata/$f" -o "$f"
done
for n in $(seq 1 16); do
  curl -fsSL --max-time 60 "$BASE/metadata/root_history/$n.root.json" -o "$n.root.json"
done
mkdir -p targets
for f in artifact.pub ctfe.pub ctfe_2022.pub fulcio.crt.pem fulcio_intermediate_v1.crt.pem fulcio_v1.crt.pem rekor.pub signing_config.json signing_config.v0.2.json signing_config_rekor_v2.v0.2.json trusted_root.json; do
  curl -fsSL --max-time 60 "$BASE/targets/$f" -o "targets/$f"
done
git add -A
if git diff --cached --quiet; then
  echo "mirror already up to date"
else
  git -c user.name=hadi -c user.email=hazard7546@gmail.com commit -m "sync TUF roots from sigstore/root-signing"
  git push origin main
fi
