# A new `-C` worktree refuses inside any working tree, not only this repository's – its `.git`
# file makes it an embedded repository there, one the next `git add -A` stages as a gitlink:
# • The default path of a run in a submodule, a sibling inside the superproject's working tree
# • A named path inside another repository's working tree, taken where git ignores it there
# • A path outside every working tree still made
_ST_SCENARIO "\e[1;96m[359] a new worktree lands in no other working tree\e[0m"
local NW_T

_ST_PZ_NEW nw-lib
_ST_PZ_C l.txt l1 "NW L1"
_ST_PZ_NEW nw-super
git -c protocol.file.allow=always submodule -q add "$TMP/pz-nw-lib" lib >/dev/null 2>&1 && git commit -qm "NW lib"
cd lib && git checkout -q main && git config user.email p@x.invalid && git config user.name P
_ST_PZ_C l.txt l2 "NW L2" && _ST_PZ_C m.txt m "NW L3"
NW_T=$(git rev-parse HEAD)
_ST_RUN --dir -d -y HEAD~1
_ST_EQ "the default path in a submodule refuses, the branch unmoved" "${RC}:$(git rev-parse HEAD)" "1:$NW_T"
_ST_OUT_HAS "naming the superproject's working tree" "path '.*/pz-nw-super/lib.git-edit' is new and inside the working tree .*/pz-nw-super – "
_ST_EQ "making no worktree there" "$([ -e "$TMP/pz-nw-super/lib.git-edit" ] && echo made):$(git -C "$TMP/pz-nw-super" status --porcelain --untracked-files=all -- lib.git-edit)" ":"
_ST_RUN -C "$TMP/nw-out" -d -y HEAD~1
_ST_EQ "a path outside every working tree is still made" "${RC}:$(git log --format=%s | tr '\n' '|')" "0:NW L3|NW L1|"
_ST_CHECK "as a worktree" test -e "$TMP/nw-out/.git"

# A named path inside another repository's working tree, unless git ignores it there
_ST_PZ_NEW nw-other
_ST_PZ_C o.txt o "NW O"
_ST_PZ_NEW nw-main
_ST_PZ_C a.txt a "NW A" && _ST_PZ_C b.txt b "NW B"
NW_T=$(git rev-parse HEAD)
_ST_RUN -C "$TMP/pz-nw-other/wt" -d -y HEAD
_ST_EQ "a new path in another repository's working tree refuses" "${RC}:$(git rev-parse HEAD):$([ -e "$TMP/pz-nw-other/wt" ] && echo made)" "1:$NW_T:"
_ST_OUT_HAS "naming that working tree" "path '.*/pz-nw-other/wt' is new and inside the working tree .*/pz-nw-other – "
print -r -- 'wt/' > "$TMP/pz-nw-other/.gitignore"
_ST_RUN -C "$TMP/pz-nw-other/wt" -d -y HEAD
_ST_EQ "one git ignores there is taken" "${RC}:$(git log --format=%s | tr '\n' '|')" "0:NW A|"
_ST_EQ "unseen by that repository's status" "$(git -C "$TMP/pz-nw-other" status --porcelain --untracked-files=all)" "?? .gitignore"
cd "$TMP/repo"
