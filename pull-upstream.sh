#!/usr/bin/env bash

set -euo pipefail

prog="$0"
cd "$(dirname "${BASH_SOURCE[0]}")"

DEFAULT_TARGET=stable

usage() {
    cat <<EOF
Usage: $prog [TARGET]

TARGET can be one of the following:

    - A Chromium release channel (stable, beta, dev, canary)
    - 'main' for tip of Dawn's main branch
    - Arbitrary Dawn commit hash

TARGET is '$DEFAULT_TARGET' by default
EOF
}

fetch_dawn_branch() {
    git fetch -v --no-tags upstream-dawn "+refs/heads/$1:refs/remotes/upstream-dawn/$1"
}

get_chromium_dawn_rev() {
    curl -fsS "https://chromiumdash.appspot.com/fetch_releases?channel=${TARGET^}&platform=Linux&num=1" | \
        jq -r '.[] | "\(.version) \(.hashes.dawn)"'
}

DAWN_REMOTE_URL=https://dawn.googlesource.com/dawn
TARGET="${1:-$DEFAULT_TARGET}"

case "${1:-}" in
    --help|-h)
        usage
        exit
        ;;
esac

if ! git remote | grep -qP '^upstream-dawn$'; then
    git remote add -t main --no-tags upstream-dawn "$DAWN_REMOTE_URL"
fi

case "$TARGET" in
    main)
        fetch_dawn_branch main
        REV="$(git rev-parse upstream-dawn/main)"
        DESC="main"
        ;;

    [0-9a-f][0-9a-f][0-9a-f][0-9a-f]*)
        fetch_dawn_branch main
        REV="$(git rev-parse --verify "$TARGET^{commit}")"
        DESC="handpick"
        ;;

    *)
        read -r VERSION REV < <(get_chromium_dawn_rev)
        BRANCH="chromium/$(cut -d. -f3 <<< "$VERSION")"  # version is MAJOR.0.BRANCH.PATCH

        if git ls-remote --exit-code -q "$DAWN_REMOTE_URL" "refs/heads/$BRANCH" >/dev/null; then
            fetch_dawn_branch "$BRANCH"
        else
            fetch_dawn_branch main
        fi

        git rev-parse -q --verify "$REV^{commit}" >/dev/null || {
            echo "dawn $REV (from chromium $VERSION) not found" >&2
            exit 1
        }

        DESC="chromium-$TARGET $VERSION"
        ;;
esac

SHORT_REV="$(git rev-parse --short $REV)"
echo "Pulling dawn @ $REV, $DESC"

# Poor man's (much faster and incompatible) git subtree merge --squash
# Each squash commit holds a subdir from dawn, parented onto that subdir's previous squash.

for sub in tint utils; do
    dir="src/$sub"
    tree="$(git rev-parse "$REV:$dir")"

    # look for git-subtree-dir too so it works with the old `git subtree`-based squash
    oldsquash="$(git log -1 -E --grep="^(git|dawn)-subtree-dir: $dir/*\$" --format=%H HEAD)"

    if [[ "$(git rev-parse "$oldsquash^{tree}")" == "$tree" ]]; then
        echo "$dir already at dawn @ $REV"
        continue
    fi

    squash="$(git commit-tree "$tree" -p "$oldsquash" \
        -m "Squash dawn $dir/ @ $SHORT_REV, $DESC" \
        -m "dawn-subtree-dir: $dir"$'\n'"dawn-rev: $REV")"

    git merge --no-ff -Xsubtree="$dir" \
        -m "Pull dawn $dir/ @ $SHORT_REV, $DESC" \
        -m "dawn-rev: $REV" \
        "$squash"
done
