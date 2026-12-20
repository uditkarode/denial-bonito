#!/bin/bash
set -euo pipefail
mkdir -p work/denial
cp denial/PKGBUILD work/denial/
ln -f work/downloads/denial-0.7.5-1-aarch64.pkg.tar.zst work/denial/
aarch64-linux-gnu-strip -o work/denial/deniald work/target/aarch64-unknown-linux-gnu/release/deniald
aarch64-linux-gnu-strip -o work/denial/settings work/target/aarch64-unknown-linux-gnu/release/settings
export PKGDEST="$PWD/work/packages" PKGEXT=.pkg.tar.zst CARCH=aarch64
export PACKAGER='Bonito build <build@localhost.invalid>'
cd work/denial
makepkg --nodeps --cleanbuild --force --noconfirm
