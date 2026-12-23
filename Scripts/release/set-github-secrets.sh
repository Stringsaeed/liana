#!/usr/bin/env bash
# Uploads the release secrets to GitHub Actions (Stringsaeed/liana) with `gh secret set`.
# Nothing is written to disk or echoed. Run once, and again whenever a credential rotates.
#
#   Scripts/release/set-github-secrets.sh \
#     --p12 ~/Desktop/DeveloperID.p12 \
#     --p8 ~/Downloads/AuthKey_ABC123XYZ.p8 --key-id ABC123XYZ --issuer 00000000-0000-0000-0000-000000000000
#
# Prompts for the .p12 password and the Homebrew tap token. All of these can be the ones Kudzu uses.
set -euo pipefail
REPO=${REPO:-Stringsaeed/liana}
P12= P8= KEY_ID= ISSUER=
while [[ $# -gt 0 ]]; do
  case $1 in
    --p12) P12=$2; shift 2 ;;
    --p8) P8=$2; shift 2 ;;
    --key-id) KEY_ID=$2; shift 2 ;;
    --issuer) ISSUER=$2; shift 2 ;;
    *) echo "unknown argument: $1" >&2; exit 1 ;;
  esac
done
[[ -f $P12 && -f $P8 && -n $KEY_ID && -n $ISSUER ]] || { sed -n '2,9p' "$0"; exit 1; }

set_secret() { printf '%s' "$2" | gh secret set "$1" --repo "$REPO" >/dev/null && echo "  ✓ $1"; }

read -rsp "Password for $(basename "$P12"): " P12_PASS; echo
IDENTITY=$(openssl pkcs12 -in "$P12" -passin "pass:$P12_PASS" -nokeys -legacy 2>/dev/null | openssl x509 -noout -subject -nameopt multiline 2>/dev/null | awk -F' = ' '/commonName/{print $2; exit}')
[[ $IDENTITY == "Developer ID Application:"* ]] || { echo "error: $P12 isn't a Developer ID Application certificate (got: ${IDENTITY:-nothing})" >&2; exit 1; }

echo "Setting secrets on $REPO:"
set_secret APPLE_CERTIFICATE "$(base64 < "$P12")"
set_secret APPLE_CERTIFICATE_PASSWORD "$P12_PASS"
set_secret APPLE_SIGNING_IDENTITY "$IDENTITY"
set_secret APPLE_API_KEY "$KEY_ID"
set_secret APPLE_API_ISSUER "$ISSUER"
set_secret APPLE_API_KEY_P8 "$(cat "$P8")"

read -rsp "Homebrew tap token (fine-grained PAT, Contents: write on Stringsaeed/homebrew-tap; Enter to skip): " TAP; echo
[[ -z $TAP ]] || set_secret HOMEBREW_TAP_TOKEN "$TAP"
echo "Done."
