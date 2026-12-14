# A staged fold whose replay changed a folded file brings the checkout along by the sync
# – which leaves the files the caller put back to the pre-fold content meanwhile, file and entry,
# as they are, an added one staying gone, named with the carry, while the replay's change merges in
_ST_SCENARIO "\e[1;96m[408] a fold's replay sync keeps a file put back\e[0m"
local RK_T RK_ORIG

_ST_PZ_NEW rk
git config rerere.enabled false
print -l 1 2 3 > f.txt && print -l a b c > g.txt && git add f.txt g.txt && git commit -qm "RK A"
RK_T=$(git rev-parse HEAD)
print -l 1 2 x > f.txt && git commit -qam "RK B"
print -r -- c > c.txt && git add c.txt && git commit -qm "RK C"
RK_ORIG=$(git rev-parse HEAD)
print -l 1 2 x y > f.txt && print -l a b C > g.txt && print -r -- n > n.txt && git add f.txt g.txt n.txt
_ST_RUN --amend-into="$RK_T"
_ST_EQ "a fold conflicting with the commit above it pauses" "$RC" "2"
# Resolved apart from what the fold read at both stops, so the replay changes the folded file
_ST_RESOLVE "$(_ST_PZ_WT)" f.txt $'1\n2\n3\nY'
git checkout -q HEAD -- g.txt && git rm -q --cached n.txt && rm n.txt
_ST_RUN --continue
_ST_EQ "the commit above conflicts in turn" "$RC" "2"
_ST_RESOLVE "$(_ST_PZ_WT)" f.txt $'1\n2\nx\nY'
_ST_RUN --continue
_ST_EQ "lands, the replay's change merged into the file left alone" "$RC:$(tr '\n' ' ' < f.txt)" "0:1 2 x Y "
_ST_EQ "the files put back kept so, their entries what landed" \
	"$(tr '\n' ' ' < g.txt):$([ -e n.txt ] && print there):$(git diff --cached --name-only | tr '\n' ' ')" "a b c ::"
_ST_OUT_HAS "named with the carry" "^Put back to the pre-fold content meanwhile.*: g\.txt, n\.txt – .*git edit --carry=${RK_ORIG:0:12}$"
_ST_OUT_LACKS "never as come along" '^Your checkout came along.*[gn]\.txt'
cd "$TMP/repo"
