# A pause at a moved commit's own step names none of that commit's own lines,
# staged clean in its other file, as lines of a moved commit still to come to take out
_ST_SCENARIO "\e[1;96m[290] a moved commit's own stop names none of its own lines to take out\e[0m"
local OS_A OS_B

_ST_PZ_NEW os1
git config rerere.enabled false
print -l l01 l02 l03 > f.txt && print -l g1 g2 > g.txt && git add . && git commit -qm "OS base"
print -l l01 l02 "fn a() {" "  body1" "  body2" "}" l03 > f.txt && git commit -qam "OS A adds a block" && OS_A=$(git rev-parse HEAD)
print -l l01 l02 "fn a() {" "  body1" "  body2 changed" "}" l03 > f.txt && print -l g1 "g line of B" g2 > g.txt
git commit -qam "OS B edits body2 and adds a g line" && OS_B=$(git rev-parse HEAD)
print x > z.txt && git add z.txt && git commit -qm "OS Z other"
GIT_EDIT_NO_SELF_RESOLVE=1 _ST_RUN --move="$OS_B" --before="$OS_A"
_ST_EQ "moved before what it edits, the moved commit's own step stops" \
	"$RC:$(grep -c "This stop builds ${OS_B:0:7}" <<<"$OUT")" "2:1"
_ST_EQ "its other file staged clean holding its own line" \
	"$(git -C "$(_ST_PZ_WT)" diff --cached HEAD -- g.txt | grep -c '^+g line of B$')" "1"
_ST_OUT_LACKS "never naming that line a moved commit's still to come" 'Staged clean, yet holding'
_ST_RUN --abort
cd "$TMP/repo"
