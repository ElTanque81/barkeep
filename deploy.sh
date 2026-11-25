#!/usr/bin/env bash
# Deploy Barkeep (pure package + realm) to the Gno.land testnet with gnokey.
#
#   ./deploy.sh <gnokey-key-name>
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
GAS_WANTED="${GAS_WANTED:-100000000}"
GAS_FEE="${GAS_FEE:-$((GAS_WANTED / 1000))ugnot}"
GNOKEY="${GNOKEY:-$(command -v gnokey || echo ./gnokey)}"
SRC_NS="${SRC_NS:-$(sed -n 's#^module = "gno.land/r/\([^/]*\)/barkeep"#\1#p' r/barkeep/gnomod.toml)}"

ADDR="$("$GNOKEY" list | sed -n "s/.*\. $KEY (local) - addr: \(g1[0-9a-z]*\).*/\1/p" | head -1)"
if [ -z "$ADDR" ]; then
  echo "key '$KEY' not found in gnokey list" >&2
  exit 1
fi

echo "Deployer:   $ADDR"
echo "Chain:      $CHAIN_ID ($REMOTE)"
echo "Package:    gno.land/p/$ADDR/bounty/v0"
echo "Realm:      gno.land/r/$ADDR/barkeep"
echo

BUILD="$(mktemp -d)"
trap 'rm -rf "$BUILD"' EXIT
cp -R p r "$BUILD/"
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

deploy "gno.land/p/$ADDR/bounty/v0" "$BUILD/p/bounty/v0"
echo "Waiting for the package to be enabled …"
sleep 15
deploy "gno.land/r/$ADDR/barkeep" "$BUILD/r/barkeep"

echo "Done. Open: https://onyx.testnets.gno.land/r/$ADDR/barkeep"
