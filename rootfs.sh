#!/bin/bash
set -euo pipefail
export BONITO=$PWD PHONEWAVE_CACHE=$PWD/work/cache
work/src/phonewave/image/build --published
image=$PHONEWAVE_CACHE/image/out/userdata.img
test -s "$image"
mv "$image" out/userdata.img
