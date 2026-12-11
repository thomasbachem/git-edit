# A squash into a newer target whose oldest member, put before it, replays empty refuses,
# nothing applied – else git's fixup takes the target into the unnamed commit before it
_ST_SCENARIO "\e[1;96m[346] a squash whose moved member replays empty refuses\e[0m"
local ME_A ME_TIP

_ST_PZ_NEW me-empty
print l1 > f && git add f && git commit -qm "ME base"
print -l l1 X > f && GIT_AUTHOR_NAME=Alice git commit -qam "ME A adds X"
ME_A=$(git rev-parse HEAD)
print l1 > f && git commit -qam "ME B removes X"
print -l l1 X > f && GIT_AUTHOR_NAME=Dave git commit -qam "ME D re-adds X"
print e > e && git add e && GIT_AUTHOR_NAME=Erin git commit -qm "ME E target"
ME_TIP=$(git rev-parse HEAD)
_ST_RUN -s="$ME_TIP" "$ME_A"
_ST_EQ "it refuses, the branch as it was, no pause or worktree left" \
	"$RC:$(git rev-parse HEAD):$(_ST_PZ_WT):$(git worktree list | wc -l | tr -d ' ')" "1:${ME_TIP}::1"
_ST_OUT_HAS "naming the target and the member that replayed empty" \
	"^The squash would fold ${ME_TIP:0:7} into a commit it never named – ${ME_A:0:7}, put before it, replayed empty – so nothing was applied$"
_ST_OUT_HAS "listing that member" "^  emptied: ${ME_A:0:7} ME A adds X$"
cd "$TMP/repo"
