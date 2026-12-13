# A file a peer writes between the sync's read and its write stays as written,
# never as a staged revert or as brought along – its entry taking what landed,
# kept on record, the mark held, named with the carry that brings it along
_ST_SCENARIO "\e[1;96m[373] a file a peer writes mid-sync stays on record\e[0m"
local CW_DROP CW_OLD

_ST_PZ_NEW cw
print -l 1 2 3 4 5 > e.txt && git add -A && git commit -qm "CW base"
print -l 1 TWO 3 4 5 > e.txt && git commit -qam "CW change 2"
CW_DROP=$(git rev-parse HEAD)
print o > o.txt && git add o.txt && git commit -qm "CW other"
CW_OLD=$(git rev-parse HEAD)
print -l 1 TWO 3 4 FIVE > e.txt
# A stand-in git writing the file as the merge ends, once
mkdir -p "$TMP/cw-git"
{
	print -r -- '#!/bin/sh'
	print -r -- "${(q)commands[git]} \"\$@\"; rc=\$?"
	print -r -- "case \" \$* \" in *\" merge-file -p \"*) if [ -e ${(q)TMP}/cw-git/arm ]; then echo 'peer wrote this' > ${(q)PWD}/e.txt; rm -f ${(q)TMP}/cw-git/arm; fi ;; esac"
	print -r -- 'exit $rc'
} > "$TMP/cw-git/git"
chmod +x "$TMP/cw-git/git"
: > "$TMP/cw-git/arm"
OUT=$(PATH="$TMP/cw-git:$PATH" GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" -d "$CW_DROP" </dev/null 2>&1)
RC=$?
_ST_EQ "a drop with a peer writing a file mid-sync lands, the write kept" "$RC:$(<e.txt)" "0:peer wrote this"
_ST_OUT_HAS "named as not brought along, changed while it ran" 'Not brought along – left as they were.*: e\.txt (changed while it ran)$'
_ST_OUT_HAS "with the carry that brings it along" 'git edit --carry'
_ST_EQ "its entry taking what landed, no staged revert" "$(git rev-parse :e.txt)" "$(git rev-parse HEAD:e.txt)"
_ST_EQ "kept on record" "$(cut -f2 "$(git rev-parse --git-path git-edit-unbrought)" 2>/dev/null)" "e.txt"
_ST_EQ "the mark held at the old tip" "$(head -1 "$(git rev-parse --git-path git-edit-brought)" 2>/dev/null | cut -d' ' -f2)" "$CW_OLD"
cd "$TMP/repo"
