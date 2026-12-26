#!/bin/sh
# Prints the folder of the skate programs that check, test, and serve the
# homepage, and builds them if they aren't there:
#
#   tools/programs.sh
#
# They're the programs of the release that release.toml names, built from
# its tag in a checkout of Skate, once, by that checkout's
# tools/toolchain.sh. SKATE_REPO is the checkout (~/Projects/skate).
#
# `UNRELEASED=1` is for a branch that prepares the homepage for a version
# with no tag yet. The programs are then built from the checkout as it is,
# which must carry that version.
#
# What a build prints goes to standard error, and the path alone to
# standard output.
set -eu

# A hook, or a tool run from one, may have pointed git elsewhere.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

fail() {
    printf 'programs: %s\n' "$*" >&2
    exit 1
}

root=$(git rev-parse --show-toplevel)
version=$(sed -n "s/^version = '\([0-9.]*\)'$/\1/p" "$root/release.toml")
[ -n "$version" ] || fail "release.toml has no \`version = 'X.Y.Z'\` line"

skate=${SKATE_REPO:-$HOME/Projects/skate}
[ -x "$skate/tools/toolchain.sh" ] || fail "there's no checkout of Skate at $skate, and its release $version checks the homepage. Clone it with \`git clone https://github.com/skate-lang/skate.git $skate\`, or set SKATE_REPO to the one you have"
cd "$skate"

if [ "${UNRELEASED-}" = 1 ]; then
    carried=$(sed -n 's/^version = "\([0-9.]*\)"$/\1/p' Cargo.toml | head -n 1)
    [ "$carried" = "$version" ] || fail "release.toml names $version, but the checkout at $skate carries $carried. UNRELEASED=1 is for the version that the checkout carries"
    cargo build --quiet --bin skate --bin skate-check --bin skate-test \
        --bin skate-serve --bin skate-build >&2
    printf '%s\n' "$(pwd)/target/debug"
    exit 0
fi

git rev-parse --quiet --verify "refs/tags/v$version" >/dev/null || fail "the checkout at $skate has no tag v$version, which release.toml names. If $version is released, get the tag with \`git -C $skate fetch --tags\`. If it isn't, set UNRELEASED=1 to use the checkout's own programs"
exec tools/toolchain.sh "v$version"
