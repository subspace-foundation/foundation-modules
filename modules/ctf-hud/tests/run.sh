#!/usr/bin/env bash
# The CTF HUD's checks, with oss-pack (oss-client's crates/oss-pack):
#
#   1. the pack passes `oss-pack validate` ([files] up to date);
#   2. the manifest's [[layout]] ids are layouts.lua's, in the same order,
#      and feature.toml's [owner] choices are some of them;
#   3. the unit tests (tests/unit.lua) pass in the client's sandbox;
#   4. the pack runs offline, with no settings, drawing `classic`;
#   5. the bundle builds and passes `oss-pack feature check`, and its pack
#      sha256 is the one in feature.toml.
#
# OSS_PACK is the oss-pack to use (default: oss-pack on the PATH).
# Until oss-pack checks feature-bundle 0.5.0 pack choices (oss-client#320),
# it refuses `[owner] settings.layout` as owner_mismatch: step 5 then checks
# the bundle without [owner] and says so. STRICT=1 makes that a failure.
set -euo pipefail

HERE=$(cd "$(dirname "$0")/.." && pwd)
OP=${OSS_PACK:-oss-pack}
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

step() { printf '== %s\n' "$*"; }

step "validate the pack"
"$OP" validate "$HERE/pack" 2>&1 | tee "$WORK/validate.log"
if grep -q 'not filled in' "$WORK/validate.log"; then
  echo "FAIL: [files] is not filled in: run oss-pack pack" >&2; exit 1
fi

step "layout ids"
python3 - "$HERE" <<'PY'
import re, sys, tomllib
here = sys.argv[1]
m = tomllib.load(open(f"{here}/pack/manifest.toml", "rb"))
ids = [l["id"] for l in m["layout"]]
lua = open(f"{here}/pack/scripts/layouts.lua").read()
want = re.findall(r"'([^']+)'", re.search(r"L\.IDS = \{([^}]*)\}", lua).group(1))
assert ids == want, f"manifest [[layout]] {ids} but layouts.lua {want}"
f = tomllib.load(open(f"{here}/feature/feature.toml", "rb"))
assert f["pack_settings"]["layout"] == {"type": "choice", "from": "layouts"}, "pack_settings.layout"
choices = f.get("owner", {}).get("settings", {}).get("layout", {}).get("choices", ids)
assert set(choices) <= set(ids) and choices, f"owner choices {choices}"
assert f["version"] == m["version"] == f["pack"]["version"], "versions differ"
print("layouts:", ", ".join(ids))
PY

step "unit tests"
T="$WORK/unit"
mkdir -p "$T/scripts"
cp -R "$HERE/pack/assets" "$HERE/pack/sounds" "$T/"
cp "$HERE/pack/scripts/main.lua" "$T/scripts/hud.lua"
cp "$HERE/pack/scripts/layouts.lua" "$T/scripts/layouts.lua"
cp "$HERE/tests/unit.lua" "$T/scripts/main.lua"
sed -n '/^\[files\]/q;p' "$HERE/pack/manifest.toml" | sed 's/^pack_id = .*/pack_id = "test.ctf-hud-unit"/' > "$T/manifest.toml"
"$OP" run "$T" --duration 0.2 > "$WORK/unit.log" 2>&1 || { cat "$WORK/unit.log"; exit 1; }
if grep -E 'error|FAIL' "$WORK/unit.log"; then exit 1; fi
grep 'unit tests:' "$WORK/unit.log"

step "run offline, no settings"
"$OP" run "$HERE/pack" --me 8192,8192,1,0 --key 0.5:F9 --duration 6 > "$WORK/run.log" 2>&1 || { cat "$WORK/run.log"; exit 1; }
if grep -iE 'error' "$WORK/run.log"; then exit 1; fi
grep -q 'CTF HUD: layout classic' "$WORK/run.log" || { echo "FAIL: not classic by default" >&2; exit 1; }
grep -q 'panel.png' "$WORK/run.log" || { echo "FAIL: the preview drew no panel" >&2; exit 1; }
echo "draws classic"

step "bundle"
cp -R "$HERE/feature" "$WORK/feature"
cp -R "$HERE/pack" "$WORK/pack"
(cd "$WORK" && "$OP" pack pack > "$WORK/pack.log" 2>&1) || { cat "$WORK/pack.log"; exit 1; }
cmp -s "$HERE/pack/manifest.toml" "$WORK/pack/manifest.toml" || { echo "FAIL: [files] is stale: run oss-pack pack" >&2; exit 1; }
ZIP=$(ls "$WORK"/*.zip)
want=$(python3 -c "import sys,tomllib;print(tomllib.load(open(sys.argv[1],'rb'))['pack']['sha256'])" "$HERE/feature/feature.toml")
have=$(shasum -a 256 "$ZIP" | cut -d' ' -f1)
[ "$want" = "$have" ] || { echo "FAIL: feature.toml pack sha256 is $want, the pack is $have" >&2; exit 1; }
mkdir -p "$WORK/out"
if ! "$OP" feature build "$WORK/feature" --pack "$ZIP" -o "$WORK/out" > "$WORK/build.log" 2>&1; then
  if grep -q 'owner_mismatch' "$WORK/build.log" && [ "${STRICT:-0}" != 1 ]; then
    echo "SKIP: this oss-pack refuses [owner] pack choices (oss-client#320); checking without [owner]"
    python3 - "$WORK/feature/feature.toml" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p).read()
s = re.sub(r"(?ms)^\[owner[^\n]*\n.*?(?=^\[|\Z)", "", s)
open(p, "w").write(s)
PY
    "$OP" feature build "$WORK/feature" --pack "$ZIP" -o "$WORK/out" > "$WORK/build.log" 2>&1 || { cat "$WORK/build.log"; exit 1; }
  else
    cat "$WORK/build.log"; exit 1
  fi
fi
"$OP" feature check "$WORK"/out/*.feature.zip
echo "all checks passed"
