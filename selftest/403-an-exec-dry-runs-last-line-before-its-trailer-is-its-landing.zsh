# An `--exec --dry-run` ends on its landing, the last line before the trailer, as a script reads it:
# • With `--at` the note that the landing leaves the cut below what it places comes above it
# • Without one, no such note – the landing last all the same
# • That line run as printed lands what the dry run built, the cut where it was
_ST_SCENARIO "\e[1;96m[403] an exec dry run's last line before its trailer is its landing\e[0m"
local DL_TIP DL_LAND
_ST_PZ_NEW dl
git config edit.followTag 'cut-*'
_ST_PZ_C A.txt A A && _ST_PZ_C B.txt B B && git tag cut-1 && _ST_PZ_C H.txt H H
DL_TIP=$(git rev-parse HEAD)
_ST_RUN --exec --dry-run --at=cut-1 -- sh -c 'echo E > E.txt && git add E.txt && git commit -qm E'
_ST_EQ "a dry run with --at lands nothing" "$RC:$(git rev-parse HEAD)" "0:$DL_TIP"
_ST_OUT_HAS "naming the cut its landing leaves below" "^The landing below leaves cut-1 under what this run placed – run it again without --dry-run for --at to take it in\$"
DL_LAND=$(print -r -- "$OUT" | tail -2 | head -1)
_ST_EQ "its last line before the trailer is the landing" "${DL_LAND%%:*}" "Land it"
_ST_RUN ${(z)${DL_LAND#Land it: git edit }}
_ST_EQ "which lands the commit at the cut, the tag where it was" \
	"$RC:$(git log --reverse --format=%s | tr '\n' ' '):$(git log -1 --format=%s cut-1)" "0:A B E H :B"
git reset -q --hard "$DL_TIP"
_ST_RUN --exec --dry-run -- sh -c 'echo F > F.txt && git add F.txt && git commit -qm F'
_ST_EQ "a dry run without --at lands nothing" "$RC:$(git rev-parse HEAD)" "0:$DL_TIP"
_ST_OUT_LACKS "nor names a cut" 'The landing below leaves'
DL_LAND=$(print -r -- "$OUT" | tail -2 | head -1)
_ST_EQ "its landing last before the trailer too" "${DL_LAND%%:*}" "Land it"
cd "$TMP/repo"
