#!/usr/bin/env bash
# What CI checks on every push, run here first: the offline tests, and wowlua-ls against its
# baseline (the step that only CI used to run, so a new finding showed up after the push).
# check.yml's syntax, ASCII, and TOC steps are in the offline tests (the rules and release specs).
# The pre-commit hook (.githooks/pre-commit) runs this; run it by hand with `bash tools/check.sh`.
#
# wowlua-ls is the version .github/workflows/check.yml pins, downloaded once into
# tools/check-cache/ (git ignores it) and checked against the release's own checksums.
set -u
cd "$(dirname "$0")/.." || exit 1

# A Lua 5.1 interpreter: on PATH, or Lua for Windows' default folder.
lua=""
for candidate in lua5.1 lua "/c/Program Files (x86)/Lua/5.1/lua.exe" "/c/Program Files/Lua/5.1/lua.exe"; do
    if command -v "$candidate" > /dev/null 2>&1; then
        lua="$candidate"
        break
    fi
done
if [ -z "$lua" ]; then
    echo "check: no Lua 5.1 interpreter found (lua5.1, lua, or Lua for Windows)" >&2
    exit 1
fi

echo "check: tests/run.lua"
"$lua" tests/run.lua > tools/check-cache.log 2>&1
status=$?
tail -n 1 tools/check-cache.log
if [ $status -ne 0 ]; then
    grep -E "FAIL|ERROR" tools/check-cache.log
    rm -f tools/check-cache.log
    echo "check: the offline tests failed" >&2
    exit 1
fi
rm -f tools/check-cache.log

version=$(sed -n 's/.*WOWLUA_LS_VERSION: *\(v[0-9.]*\).*/\1/p' .github/workflows/check.yml | head -n 1)
if [ -z "$version" ]; then
    echo "check: no WOWLUA_LS_VERSION in .github/workflows/check.yml" >&2
    exit 1
fi
case "$(uname -s)" in
    Linux*) asset="wowlua_ls-x86_64-unknown-linux-gnu" ;;
    Darwin*)
        if [ "$(uname -m)" = "arm64" ]; then
            asset="wowlua_ls-aarch64-apple-darwin"
        else
            asset="wowlua_ls-x86_64-apple-darwin"
        fi ;;
    *) asset="wowlua_ls-x86_64-pc-windows-msvc.exe" ;;
esac
dir="tools/check-cache/$version"
bin="$dir/$asset"
if [ ! -x "$bin" ]; then
    echo "check: downloading wowlua-ls $version"
    mkdir -p "$dir"
    base="https://github.com/TradeSkillMaster/wowlua-ls/releases/download/$version"
    if ! curl -fsSL -o "$bin.part" "$base/$asset" || ! curl -fsSL -o "$dir/checksums.txt" "$base/checksums.txt"; then
        rm -f "$bin.part"
        echo "check: couldn't download wowlua-ls $version" >&2
        exit 1
    fi
    want=$(grep " $asset\$" "$dir/checksums.txt" | cut -d ' ' -f 1)
    have=$(sha256sum "$bin.part" | cut -d ' ' -f 1)
    if [ -z "$want" ] || [ "$want" != "$have" ]; then
        rm -f "$bin.part"
        echo "check: wowlua-ls $version doesn't match the release's checksum" >&2
        exit 1
    fi
    mv "$bin.part" "$bin"
    chmod +x "$bin"
fi

echo "check: wowlua-ls $version"
# Its summary ("Checked N files") goes to stderr; tests/wowlua.lua needs it to know the run ended.
"$bin" check . > "$dir/out.txt" 2>&1 || true
if ! "$lua" tests/wowlua.lua "$dir/out.txt"; then
    echo "check: wowlua-ls has findings that aren't in tests/wowlua-baseline.txt (see above)" >&2
    exit 1
fi
