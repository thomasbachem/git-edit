# The pushed guard reads past a shallow clone's boundary, which git's own walk stops at:
# • After a depth-limited fetch, the boundary's parent and all below it count as pushed – a reword,
#   an auto fold's target, a records batch and an `--exec` result each refusing as without the graft
# • Where the boundary's parents are missing, a commit not above it may be pushed – refused, naming
#   the deepening, `--allow-pushed` lifting it
# • A commit above every boundary stays unpushed, as in a plain `--depth=1` clone
_ST_SCENARIO "\e[1;96m[368] a shallow clone's graft never hides pushed commits\e[0m"
local SG_U3 SG_L1 SG_TIP
_ST_PZ_NEW sg-up
_ST_PZ_C f1 1 "SG U1"
_ST_PZ_C f2 2 "SG U2"
_ST_PZ_C f3 3 "SG U3"
cd "$TMP" && rm -rf pz-sg && git clone -q --depth=2 "file://$TMP/pz-sg-up" pz-sg 2>/dev/null && cd pz-sg || return
git config user.email p@x.invalid && git config user.name P
SG_U3=$(git rev-parse HEAD)
_ST_PZ_C l1 l1 "SG L1"
SG_L1=$(git rev-parse HEAD)
_ST_PZ_C l2 l2 "SG L2"
SG_TIP=$(git rev-parse HEAD)
_ST_RUN -M --text="SG U3 reworded" "$SG_U3"
_ST_EQ "before any fetch, the remote's tip refuses as pushed" "$RC:$(git rev-parse HEAD)" "1:$SG_TIP"

# Upstream moves one commit on, fetched at depth 1 – origin/main a new boundary, U3 its parent
git -C "$TMP/pz-sg-up" commit -q --allow-empty -m "SG U4"
git fetch -q --depth=1 origin
_ST_EQ "the fetch leaves origin/main's history cut off above U3" \
	"$(git cat-file -p origin/main | sed -n 's/^parent //p'):$(git for-each-ref --contains "$SG_U3" refs/remotes | wc -l | tr -d ' ')" "$SG_U3:0"
_ST_RUN -M --text="SG U3 reworded" "$SG_U3"
_ST_EQ "a reword of the boundary's parent refuses" "$RC:$(git rev-parse HEAD)" "1:$SG_TIP"
_ST_OUT_HAS "as pushed, naming the ref" "Commit ${SG_U3:0:7} is already pushed (on: origin/main)"
_ST_RUN_IN "--- ${SG_U3:0:12}
SG U3 batch" -M --text -
_ST_EQ "a records batch naming it refuses" "$RC:$(git rev-parse HEAD)" "1:$SG_TIP"
_ST_OUT_HAS "as pushed (records)" "Commit ${SG_U3:0:7} is already pushed (on: origin/main)"
echo 33 > f3 && git add f3
_ST_RUN --amend-into=auto
_ST_EQ "an auto fold blaming it refuses, the change still staged" "$RC:$(git rev-parse HEAD):$(git diff --cached --name-only)" "1:$SG_TIP:f3"
_ST_OUT_HAS "as a pushed target" "last touched by a pushed commit (${SG_U3:0:7})"
git reset -q --hard "$SG_TIP"
_ST_RUN --exec -- env 'GIT_SEQUENCE_EDITOR=sed -i.bak 1s/^pick/reword/' 'GIT_EDITOR=sed -i.bak 1s/^SG.U3$/SG-U3-exec/' git rebase -qi HEAD~3
_ST_EQ "an exec rewording it refuses" "$RC:$(git rev-parse HEAD)" "1:$SG_TIP"
_ST_OUT_HAS "naming it pushed" "takes ${SG_U3:0:7} off main (on: origin/main)"
_ST_RUN -M --text="SG L1 reworded" "$SG_L1"
_ST_EQ "a reword of the unpushed commit above it lands" "$RC:$(git log -1 --format=%s HEAD~1):$(git rev-parse HEAD~2)" "0:SG L1 reworded:$SG_U3"
_ST_RUN --allow-pushed -M --text="SG U3 allowed" "$SG_U3"
_ST_EQ "--allow-pushed lands the pushed one" "$RC:$(git log -1 --format=%s HEAD~2)" "0:SG U3 allowed"
git reset -q --hard "$SG_TIP"

# Two more upstream, fetched at depth 1 – the new boundary's parent never reaches the clone
git -C "$TMP/pz-sg-up" commit -q --allow-empty -m "SG U5"
git -C "$TMP/pz-sg-up" commit -q --allow-empty -m "SG U6"
git fetch -q --depth=1 origin
_ST_EQ "the boundary's parent is missing" "$(git cat-file -e "$(git cat-file -p origin/main | sed -n 's/^parent //p')" 2>/dev/null || echo missing)" "missing"
_ST_RUN -M --text="SG L1 reworded" "$SG_L1"
_ST_EQ "a commit not above the boundary refuses, as it may lie below" "$RC:$(git rev-parse HEAD)" "1:$SG_TIP"
_ST_OUT_HAS "naming the doubt, the ref and the boundary" "Commit ${SG_L1:0:7} may already be pushed (on: origin/main) – this shallow clone's history of origin/main ends at $(git rev-parse --short=7 origin/main)"
_ST_OUT_HAS "and the deepening" 'git fetch --deepen=<n>, or git fetch --unshallow – or pass --allow-pushed'
_ST_RUN --allow-pushed -M --text="SG L1 allowed" "$SG_L1"
_ST_EQ "--allow-pushed lands it" "$RC:$(git log -1 --format=%s HEAD~1)" "0:SG L1 allowed"
git reset -q --hard "$SG_TIP"

# A plain depth-1 clone – the local commits above its one boundary stay unpushed
cd "$TMP" && rm -rf pz-sg1 && git clone -q --depth=1 "file://$TMP/pz-sg-up" pz-sg1 2>/dev/null && cd pz-sg1 || return
git config user.email p@x.invalid && git config user.name P
_ST_PZ_C l1 l1 "SG1 L1"
_ST_PZ_C l2 l2 "SG1 L2"
_ST_RUN -M --text="SG1 L1 reworded" HEAD~1
_ST_EQ "a depth-1 clone's own commit rewords" "$RC:$(git log -1 --format=%s HEAD~1):$(git rev-parse HEAD~2)" "0:SG1 L1 reworded:$(git rev-parse origin/main)"
_ST_RUN -d -y HEAD
_ST_EQ "and drops" "$RC:$(git log -1 --format=%s)" "0:SG1 L1 reworded"
cd "$TMP/repo"
