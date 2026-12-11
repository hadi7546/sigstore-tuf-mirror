# sigstore-tuf-mirror

A mirror of Sigstore's **public** TUF trust-root metadata, in the flat layout
cosign's TUF client expects (`timestamp.json`, `snapshot.json`, `targets.json`,
`root.json`, `1.root.json` ... `16.root.json`, `targets/*`).

Source: https://github.com/sigstore/root-signing (`metadata/` + `targets/`).

## Why this exists

Some servers (e.g. a VPS in Iran) get HTTP 403 from
`tuf-repo-cdn.sigstore.dev`, so `cosign verify` cannot refresh its trusted
root and fails. Pointing cosign at this mirror fixes that:

```
TUF_MIRROR=https://raw.githubusercontent.com/hadi7546/sigstore-tuf-mirror/main
cosign verify --certificate-identity ... --certificate-oidc-issuer ... <image>
```

Contents are Sigstore's public trust roots only. No secrets, no private data.

## Keeping it fresh

`timestamp.json` expires about weekly. Re-sync from upstream:

```
./sync.sh   # re-downloads from sigstore/root-signing, commits + pushes if changed
```

Run at least every 5 days, or cosign verification starts failing on expiry.
