# Two runs that once ended on a trailer claiming more than they did:
# • `--undo --verify` refuses, as the check would never run – the run left in place
# • A re-run whose script was moved away mid-run ends on an error trailer saying run it again,
#   as does one whose start directory a peer's landing removed
_ST_SCENARIO "\e[1;96m[300] an undo takes no check and a re-run needs its script\e[0m"
local UG_FOLDED UG_COPY

_ST_PZ_NEW ug1
_ST_PZ_C a.txt a "UG A"
_ST_PZ_C b.txt b "UG B"
print -r -- b2 > b.txt && git add b.txt
_ST_RUN --amend-into=HEAD -- b.txt
UG_FOLDED=$(git rev-parse HEAD)
_ST_RUN --undo --verify="touch '$TMP/ug-ran'; false"
_ST_EQ "--undo --verify refuses, the run it would undo kept" "$RC:$(git rev-parse HEAD):$([ -e "$TMP/ug-ran" ] && print ran)" "1:$UG_FOLDED:"
_ST_OUT_HAS "saying the check can't gate it" '^git-edit: error – --verify cannot gate --undo – nothing was undone$'
_ST_RUN --undo
_ST_EQ "while a bare --undo takes it back" "$RC:$(git show HEAD:b.txt)" "0:b"

# A copy of the script, which the gate moves away as an upgrade would, after moving `main`
_ST_PZ_NEW ug2
_ST_PZ_C a.txt a "UG A"
_ST_PZ_C b.txt b "UG B"
_ST_PZ_C c.txt c "UG C"
mkdir -p "$TMP/ug-copy"
cp -p "$SELF" "$TMP/ug-copy/git-edit"
# By its resolved path, as the run names itself – macOS's `TMPDIR` sits behind the `/var` link
UG_COPY=${TMP:A}/ug-copy/git-edit
cat > "$TMP/ug-race.sh" <<RACE
#!/bin/sh
[ -e "$UG_COPY" ] || exit 0
git update-ref -m "commit: peer" refs/heads/main "\$(git commit-tree -p refs/heads/main -m peer "refs/heads/main^{tree}")"
mv "$UG_COPY" "$UG_COPY.old"
RACE
chmod +x "$TMP/ug-race.sh"
export GIT_EDIT_NO_RERUN=
OUT=$(GIT_EDIT_NO_AUTO_OPEN=1 "$UG_COPY" --verify="$TMP/ug-race.sh" -d HEAD~1 </dev/null 2>&1)
RC=$?
export GIT_EDIT_NO_RERUN=1
_ST_EQ "a re-run whose script is gone refuses, nothing applied" "$RC:$(git log --format=%s | tr '\n' ,)" "1:peer,UG C,UG B,UG A,"
_ST_OUT_HAS "after saying it would run again" '^Lost the race – .* re-run 1 of 2'
_ST_EQ "ending on one trailer" "$(grep -c '^git-edit: ' <<<"$OUT"):${${OUT##*$'\n'}%% –*}" "1:git-edit: error"
_ST_OUT_HAS "naming the script gone and the rerun" "the re-run can't start, as $UG_COPY is gone, so run it again$"

# A run from a folder the gate removes after moving `main`
_ST_PZ_NEW ug3
_ST_PZ_C a.txt a "UG A"
_ST_PZ_C b.txt b "UG B"
_ST_PZ_C c.txt c "UG C"
mkdir sub
cat > "$TMP/ug-race.sh" <<RACE
#!/bin/sh
[ -d "$TMP/pz-ug3/sub" ] || exit 0
git update-ref -m "commit: peer" refs/heads/main "\$(git commit-tree -p refs/heads/main -m peer "refs/heads/main^{tree}")"
rmdir "$TMP/pz-ug3/sub"
RACE
export GIT_EDIT_NO_RERUN=
OUT=$(cd sub && GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" --verify="$TMP/ug-race.sh" -d HEAD~1 </dev/null 2>&1)
RC=$?
export GIT_EDIT_NO_RERUN=1
_ST_EQ "a re-run whose start directory is gone refuses, nothing applied" "$RC:$(git log --format=%s | tr '\n' ,)" "1:peer,UG C,UG B,UG A,"
_ST_OUT_HAS "naming the directory gone and the rerun" "the re-run can't start, as $PWD/sub is gone, so run it again$"

cd "$TMP/repo"
