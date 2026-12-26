#!/bin/sh
# Checks and tests the homepage with the release that release.toml names
# (`make test`):
#
#   1. both skate.toml files name that release's minor version;
#   2. its copies of the release's files are the release's: the Prism
#      grammar frozen into docs/<minor>/, Prism itself, and the mark,
#      which the project can't embed from outside its folder;
#   3. `skate check` and `skate test` pass on the homepage and on the
#      examples app whose code it shows, with the release's programs
#      (tools/programs.sh);
#   4. a snippet that stops compiling fails the check: a copy of the
#      examples app with one snippet broken is refused, naming its file;
#   5. the refused card's code, examples/refused/, is refused with
#      exactly the codes its comments name: each file, checked as a
#      project of its own that grants nothing, gives one diagnostic for
#      each `// E<code>:` comment, of that code, in the lines from the
#      comment to the next blank line, and no other.
#
# With `UNRELEASED=1`, for a branch that prepares the next version, the
# programs and the files are those of the Skate checkout as it is. The
# grammar is then the live one, editors/prism/prism-skate.js, because
# docs/<minor>/ has no copy of it until the release.
set -eu

# A hook, or a tool run from one, may have pointed git elsewhere.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

root=$(git rev-parse --show-toplevel)
cd "$root"

fail() {
    printf 'homepage: %s\n' "$*" >&2
    exit 1
}

# It fails, and says why, if there's no version, checkout, or tag.
bin=$(tools/programs.sh)
PATH="$bin:$PATH"
export PATH

version=$(sed -n "s/^version = '\([0-9.]*\)'$/\1/p" release.toml)
minor=${version%.*}
skate=${SKATE_REPO:-$HOME/Projects/skate}

for project in skate.toml examples/skate.toml; do
    grep -qx "skate = '$minor'" "$project" ||
        fail "release.toml names $version, so $project needs the line \`skate = '$minor'\`"
done

# Fails unless $1 has the bytes of Skate's file $2.
same() {
    if [ "${UNRELEASED-}" = 1 ]; then
        cmp -s "$1" "$skate/$2" ||
            fail "$1 differs from Skate's $2: copy it with \`cp $skate/$2 $1\`"
    else
        git -C "$skate" cat-file -e "v$version:$2" 2>/dev/null ||
            fail "Skate's tag v$version has no $2, which $1 is a copy of"
        git -C "$skate" show "v$version:$2" | cmp -s - "$1" ||
            fail "$1 differs from Skate $version's $2: copy it with \`git -C $skate show v$version:$2 > $1\`"
    fi
}
if [ "${UNRELEASED-}" = 1 ]; then
    grammar=editors/prism/prism-skate.js
    release="Skate $version, not released yet (the programs of $skate),"
else
    grammar="docs/$minor/prism-skate.js"
    release="Skate $version"
fi
same assets/prism-skate.js "$grammar"
same assets/prism.js docs/site/prism.js
same assets/favicon.svg docs/site/favicon.svg

skate check skate.toml
skate test skate.toml
skate check examples/skate.toml
skate test examples/skate.toml

# The witness: the total's match losing its `AmountOff` arm, which a
# match over a `Coupon` can't do without. The copy passes before it's
# broken, so the refusal is the snippet's.
copy="$root/target/test/examples"
rm -rf "$copy"
mkdir -p "$(dirname "$copy")"
cp -R examples "$copy"
skate check "$copy/skate.toml" >/dev/null || fail "the examples app's copy in $copy doesn't pass before it's broken"
arm='        AmountOff => total - coupon.amount,'
grep -qxF "$arm" "$copy/src/index.sk8" ||
    fail "examples/src/index.sk8 no longer has \`$arm\`: point this witness at another snippet line"
grep -vxF "$arm" "$copy/src/index.sk8" >"$copy/src/index.sk8.new"
mv "$copy/src/index.sk8.new" "$copy/src/index.sk8"
if grep -qxF "$arm" "$copy/src/index.sk8"; then
    fail "the witness didn't break the snippet"
fi
if report=$(skate check "$copy/skate.toml" 2>&1); then
    fail "a broken snippet passed \`skate check\`: the homepage could show code that doesn't compile"
fi
case "$report" in
    *E0506*src/index.sk8*) ;;
    *) fail "the broken snippet's refusal isn't the missing arm's, E0506, in its file:
$report" ;;
esac
rm -rf "$copy"

# The refused card. Each file is checked in a project of its own whose
# skate.toml grants nothing, and each diagnostic is written as the
# line of the comment whose lines it's in and its code, for comparing
# with each comment's line and the code it names.
refused="$root/target/test/refused"
count=0
for file in examples/refused/*.sk8; do
    rm -rf "$refused"
    mkdir -p "$refused/src"
    printf "[project]\nskate = '%s'\n" "$minor" >"$refused/skate.toml"
    cp "$file" "$refused/src/index.sk8"
    # The lines from each `// E0719: …` to the next blank line, each
    # with its comment's: `<line> <comment's line>`.
    awk '
        /^[[:space:]]*\/\/ E[0-9][0-9][0-9][0-9]:/ {
            block = NR
            next
        }
        /^[[:space:]]*$/ { block = "" }
        block != "" { print NR, block }
    ' "$file" >"$refused/blocks"
    expected=$(awk '
        /^[[:space:]]*\/\/ E[0-9][0-9][0-9][0-9]:/ {
            code = $0
            sub(/^[[:space:]]*\/\/ /, "", code)
            sub(/:.*/, "", code)
            print NR, code
        }
    ' "$file" | sort)
    [ -n "$expected" ] || fail "$file has no \`// E<code>:\` comment: say which code each line is refused with"
    if json=$(skate check --format json "$refused/skate.toml"); then
        fail "$file passed \`skate check\`: each of its lines should be refused"
    fi
    # Each diagnostic's code and its primary label's file and line, from
    # the JSON diagnostics (a public interface).
    found=$(printf '%s\n' "$json" | awk '
        NR == FNR {
            block[$1] = $2
            next
        }
        /^[[:space:]]*"code": / {
            code = $2
            gsub(/[",]/, "", code)
        }
        /"primary": true/ { primary = 1 }
        /"primary": false/ { primary = 0 }
        primary && /"file": / {
            file = $2
            gsub(/[",]/, "", file)
        }
        primary && /"startLine": / {
            line = $2
            gsub(/,/, "", line)
            where = (file == "src/index.sk8" && (line in block)) ? block[line] : "outside-" file ":" line
            print where, code
            primary = 0
        }
    ' "$refused/blocks" - | sort)
    [ "$found" = "$expected" ] || fail "$file isn't refused as its comments say. Each comment's line and code:
$expected
and each diagnostic's comment line (or where it is, outside one) and code:
$found
$(skate check "$refused/skate.toml" 2>&1)"
    count=$((count + $(printf '%s\n' "$expected" | wc -l)))
done
rm -rf "$refused"
echo "homepage: $release checks and tests the homepage and its examples, refuses a broken snippet, and refuses the refused card's $count lines with the codes they name"
