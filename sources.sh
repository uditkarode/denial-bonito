#!/bin/bash
set -euo pipefail
mkdir -p work/src

checkout() {
    local name=$1 commit=$2
    local dir=work/src/$name
    if [[ ! -e $dir/.git ]]; then
        git init -q "$dir"
        git -C "$dir" remote add origin "https://github.com/denialwm/$name.git"
    fi
    if ! git -C "$dir" rev-parse --verify HEAD >/dev/null 2>&1; then
        git -C "$dir" fetch --depth=1 origin "$commit"
        git -C "$dir" checkout --detach "$commit"
    fi
    [[ $(git -C "$dir" rev-parse HEAD) == "$commit" ]] || {
        echo "Expected $name at $commit. Move $dir aside and rebuild." >&2
        exit 1
    }
    git -C "$dir" diff --quiet
    if [[ $# == 2 ]]; then
        git -C "$dir" diff --cached --quiet
        return
    fi
    local patch=$PWD/$3
    if git -C "$dir" diff --cached --quiet; then
        git -C "$dir" apply --index "$patch"
    else
        git -C "$dir" apply --reverse --check --index "$patch"
    fi
}

checkout denial ea1385fefc956e647e1fc55b0f7e963ad343bb20 denial/home-strip.patch
settings_rev() {
    python3 -c 'import json, sys; print(json.load(sys.stdin)[sys.argv[1]]["revision"])' "$1" \
        < work/src/denial/settings/SOURCE_LOCK.json
}
checkout denial-apps "$(settings_rev denial_apps)" denial/battery.patch
checkout gpui "$(settings_rev gpui)"
checkout linux-perpetua 538e1ecdccb1afa4b509abc2713bc640c7d0242c kernel/bonito.patch
checkout phonewave 8ad05d07263b6338f8b6d995c986e9bc5171655b phonewave.patch
