# A resume reads as markers what git writes past its plain ones:
# • A CRLF file's separator, left behind as `=======\r`, continues the conflict as its LF twin does
# • A rename collision's nested size-8 markers, left behind under the outer conflict's side, do too
_ST_SCENARIO "\e[1;96m[353] a resume reads CRLF and nested markers as markers\e[0m"
local CM_WT CM_OLD

# A drop conflicts, the resolution keeping both sides and dropping only the `<`/`>` lines
_ST_PZ_NEW cm-crlf
git config rerere.enabled false
print -rn -- $'x\r\nm\r\ny\r\n' > f.txt && git add f.txt && git commit -qm "CM base"
print -rn -- $'x\r\nA\r\ny\r\n' > f.txt && git commit -qam "CM A"
print -rn -- $'x\r\nB\r\ny\r\n' > f.txt && git commit -qam "CM B"
CM_OLD=$(git rev-parse HEAD)
_ST_RUN -d -y HEAD~1
CM_WT=$(_ST_PZ_WT)
LC_ALL=C grep -av -e '^<<<<<<<' -e '^>>>>>>>' "${CM_WT:-$ST_NO_WT}/f.txt" > "$TMP/cm-f" && cat "$TMP/cm-f" > "${CM_WT:-$ST_NO_WT}/f.txt"
_ST_RUN --continue
_ST_EQ "a CRLF separator left behind keeps the pause, the branch unmoved" "$RC:$(git rev-parse HEAD)" "2:$CM_OLD"
_ST_OUT_HAS "continuing the conflict" "Conflict continues – resolve more files"
print -rn -- $'x\r\nB\r\ny\r\n' > "${CM_WT:-$ST_NO_WT}/f.txt"
_ST_RUN --continue
_ST_EQ "and once gone the resume lands" "$RC:$(git show HEAD:f.txt | cat -v | tr '\n' '|')" "0:x^M|B^M|y^M|"

# An `--onto` pausing on a rename collision, the resolution taking the outer conflict's `HEAD` side
_ST_PZ_NEW cm-nested
git config rerere.enabled false
print -l a1 a2 a3 a4 a5 a6 > a.txt && print -l b1 b2 b3 b4 b5 b6 > b.txt && git add -A && git commit -qm "CM base"
git checkout -qb side
git mv a.txt c.txt && print -l a1 a2 SA a4 a5 a6 > c.txt && print -l b1 b2 SB b4 b5 b6 > b.txt && git add -A && git commit -qm "CM side"
git checkout -q main
git mv b.txt c.txt && print -l b1 b2 MB b4 b5 b6 > c.txt && print -l a1 a2 MA a4 a5 a6 > a.txt && git add -A && git commit -qm "CM main"
git checkout -q side
CM_OLD=$(git rev-parse HEAD)
_ST_RUN --onto=main
CM_WT=$(_ST_PZ_WT)
_ST_EQ "the collision pauses" "$RC" "2"
# Nested markers are merge-ort's – an older git's merge writes none
if [ "$(LC_ALL=C grep -c '^<<<<<<<< ' "${CM_WT:-$ST_NO_WT}/c.txt")" = 2 ]; then
	awk '/^<<<<<<< /{next} /^=======$/{s=1;next} /^>>>>>>> /{s=0;next} !s' "${CM_WT:-$ST_NO_WT}/c.txt" > "$TMP/cm-c" && cat "$TMP/cm-c" > "${CM_WT:-$ST_NO_WT}/c.txt"
	_ST_RUN --continue
	_ST_EQ "nested markers left behind keep the pause, the branch unmoved" "$RC:$(git rev-parse HEAD)" "2:$CM_OLD"
fi
_ST_RUN --abort
cd "$TMP/repo"
