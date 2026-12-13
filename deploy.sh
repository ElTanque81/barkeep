#!/usr/bin/env bash
# Deploy Barkeep (pure package + realm) to Gno.land with gnokey.
# Testnet (default): onyx-1. Mainnet: CHAIN_ID=gnoland-1 REMOTE=https://rpc.gno.land:443
#
#   ./deploy.sh <gnokey-key-name>            # v0 (first release)
#   VERSION=v1 ./deploy.sh <gnokey-key-name> # v1 (current)
#
# The packages are deployed under the key's address-based namespace
# (gno.land/p/<g1addr>/bounty/v0 and gno.land/r/<g1addr>/barkeep), so no
# name registration is needed. The source files keep the namespace written
# in them; this script rewrites it to your address in a temporary copy.
set -euo pipefail

KEY="${1:-}"
if [ -z "$KEY" ]; then
  echo "usage: ./deploy.sh <gnokey-key-name>" >&2
  exit 1
fi

CHAIN_ID="${CHAIN_ID:-onyx-1}"
REMOTE="${REMOTE:-https://rpc.onyx.testnets.gno.land:443}"
case "$CHAIN_ID" in
  gnoland-1) WEB="https://gno.land" ;;
  onyx-1)    WEB="https://onyx.testnets.gno.land" ;;
  *)         WEB="${WEB:-}" ;;
esac
GAS_WANTED="${GAS_WANTED:-100000000}"
GAS_FEE="${GAS_FEE:-$((GAS_WANTED / 1000))ugnot}"
GNOKEY="${GNOKEY:-$(command -v gnokey || echo ./gnokey)}"
VERSION="${VERSION:-v0}"
case "$VERSION" in
  v0) PKG_DIR=p/bounty/v0; REALM_DIR=r/barkeep;    PKG_SUB=bounty/v0; REALM_SUB=barkeep ;;
  v1) PKG_DIR=p/bounty/v1; REALM_DIR=r/barkeep/v1; PKG_SUB=bounty/v1; REALM_SUB=barkeep/v1 ;;
  *) echo "unknown VERSION $VERSION" >&2; exit 1 ;;
esac
SRC_NS="${SRC_NS:-$(sed -n 's#^module = "gno.land/r/\([^/]*\)/barkeep"#\1#p' r/barkeep/gnomod.toml)}"

ADDR="$("$GNOKEY" list | sed -n "s/.*\. $KEY (local) - addr: \(g1[0-9a-z]*\).*/\1/p" | head -1)"
if [ -z "$ADDR" ]; then
  echo "key '$KEY' not found in gnokey list" >&2
  exit 1
fi

echo "Deployer:   $ADDR"
echo "Chain:      $CHAIN_ID ($REMOTE)"
echo "Version:    $VERSION"
echo "Package:    gno.land/p/$ADDR/$PKG_SUB"
echo "Realm:      gno.land/r/$ADDR/$REALM_SUB"
echo

BUILD="$(mktemp -d)"
trap 'rm -rf "$BUILD"' EXIT
mkdir -p "$BUILD/pkg" "$BUILD/realm"
cp "$PKG_DIR"/*.gno "$PKG_DIR"/gnomod.toml "$BUILD/pkg/"
cp "$REALM_DIR"/*.gno "$REALM_DIR"/gnomod.toml "$BUILD/realm/"
if [ "$SRC_NS" != "$ADDR" ]; then
  find "$BUILD" -type f \( -name '*.gno' -o -name 'gnomod.toml' \) -print0 |
    xargs -0 perl -pi -e "s#gno\.land/([pr])/\Q$SRC_NS\E/#gno.land/\$1/$ADDR/#g"
fi

deploy() {
  local path="$1" dir="$2"
  echo "==> addpkg $path"
  "$GNOKEY" maketx addpkg \
    -pkgpath "$path" \
    -pkgdir "$dir" \
    -gas-fee "$GAS_FEE" -gas-wanted "$GAS_WANTED" \
    -chainid "$CHAIN_ID" -remote "$REMOTE" \
    "$KEY"
  echo
}

deploy "gno.land/p/$ADDR/$PKG_SUB" "$BUILD/pkg"
echo "Waiting for the package to be enabled …"
sleep 15
deploy "gno.land/r/$ADDR/$REALM_SUB" "$BUILD/realm"

echo "Done. New packages are reviewed automatically before they are enabled."
[ -n "$WEB" ] && echo "Open: $WEB/r/$ADDR/$REALM_SUB"
