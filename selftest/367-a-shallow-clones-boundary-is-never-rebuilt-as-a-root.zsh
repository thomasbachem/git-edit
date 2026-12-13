# A shallow clone's boundary commit – git reading it as a root, its parents grafted away – is never
# rebuilt, as that would cut the branch off the history its object names:
# • A reword refuses, on either engine, as does a fold, `auto` or named, `--allow-pushed` or not
# • A drop, squash, reorder, move, split, edit, placement before it or records batch refuses alike
# • An `--exec` result rebuilding it as a root refuses, even under `--allow-pushed`
# • A rewrite above it lands, the boundary kept as its parent – and once deepened, it lands too
_ST_SCENARIO "\e[1;96m[367] a shallow clone's boundary is never rebuilt as a root\e[0m"
local SB_S SB_P SB_L1 SB_TIP SB_ENG SB_ARGS SB_AT
_ST_PZ_NEW sb-up
_ST_PZ_C a.txt a "SB U1"
SB_P=$(git rev-parse HEAD)
printf 'x\ny\n' > b.txt && git add b.txt && git commit -qm "SB U2" && git tag v1.0
SB_S=$(git rev-parse HEAD)
# A release tag cloned alone – no remote-tracking branch, so no pushed guard stands in the way
cd "$TMP" && rm -rf pz-sb && git clone -q --depth=1 --branch v1.0 "file://$TMP/pz-sb-up" pz-sb 2>/dev/null && cd pz-sb || return
git config user.email p@x.invalid && git config user.name P && git switch -q -c work
_ST_PZ_C l1.txt l1 "SB L1"
SB_L1=$(git rev-parse HEAD)
_ST_PZ_C l2.txt l2 "SB L2"
SB_TIP=$(git rev-parse HEAD)
_ST_EQ "the clone is shallow, its boundary the tag's commit" "$(git rev-parse --is-shallow-repository):$(git rev-list --max-parents=0 HEAD)" "true:$SB_S"

for SB_ENG in replay walk; do
	if [ $SB_ENG = walk ]; then GIT_EDIT_NO_REPLAY=1 _ST_RUN -M --text="SB U2 reworded" "$SB_S"; else _ST_RUN -M --text="SB U2 reworded" "$SB_S"; fi
	_ST_EQ "a reword of the boundary refuses, the branch unmoved ($SB_ENG)" "$RC:$(git rev-parse HEAD)" "1:$SB_TIP"
	_ST_OUT_HAS "naming where the history ends ($SB_ENG)" "Commit ${SB_S:0:7} is where this shallow clone's history ends"
	_ST_OUT_HAS "and how to deepen it ($SB_ENG)" 'git fetch --deepen=<n>, or git fetch --unshallow'
	if [ $SB_ENG = walk ]; then GIT_EDIT_NO_REPLAY=1 _ST_RUN -M --text="SB L1 $SB_ENG" "$SB_L1"; else _ST_RUN -M --text="SB L1 $SB_ENG" "$SB_L1"; fi
	_ST_EQ "a reword above it lands, the boundary its parent ($SB_ENG)" \
		"$RC:$(git log -1 --format=%s HEAD~1):$(git rev-parse HEAD~2):$(git rev-list --count HEAD)" "0:SB L1 $SB_ENG:$SB_S:3"
	git reset -q --hard "$SB_TIP"
done

# The rebase-based fold, its target blamed or named – `--allow-pushed` lifting nothing here
printf 'x\nY\n' > b.txt && git add b.txt
_ST_RUN --amend-into=auto
_ST_EQ "an auto fold blaming the boundary refuses, the change still staged" "$RC:$(git rev-parse HEAD):$(git diff --cached --name-only)" "1:$SB_TIP:b.txt"
_ST_OUT_HAS "naming the boundary" "Commit ${SB_S:0:7} is where this shallow clone's history ends"
_ST_RUN --amend-into="$SB_S" --allow-pushed
_ST_EQ "a fold naming it refuses under --allow-pushed too" "$RC:$(git rev-parse HEAD)" "1:$SB_TIP"
git reset -q --hard "$SB_TIP"
printf 'l1\nmore\n' > l1.txt && git add l1.txt
_ST_RUN --amend-into="$SB_L1"
_ST_EQ "a fold into the commit above it lands, the boundary kept" "$RC:$(git show HEAD~1:l1.txt | tail -1):$(git rev-parse HEAD~2)" "0:more:$SB_S"
git reset -q --hard "$SB_TIP"

# Every other mode reaching it – each refusing before it moves anything
for SB_ARGS in "-d -y $SB_S" "-s $SB_S $SB_L1" "--reorder $SB_L1 $SB_S $SB_TIP" "--move=$SB_L1 --before=$SB_S" \
	"--split=$SB_S --text=SB-split -- b.txt" "-e $SB_S" "--allow-pushed -S $SB_S $SB_L1"; do
	_ST_RUN ${=SB_ARGS}
	_ST_EQ "git edit ${${${SB_ARGS//$SB_S/<boundary>}//$SB_L1/<above>}//$SB_TIP/<tip>} refuses, the branch unmoved" "$RC:$(git rev-parse HEAD):$(git status --porcelain | wc -l | tr -d ' ')" "1:$SB_TIP:0"
	_ST_OUT_HAS "naming the boundary (${${SB_ARGS#--allow-pushed }%%[= ]*})" "Commit ${SB_S:0:7} is where this shallow clone's history ends"
	# A pause a regression left would refuse every run after it for being in flight
	[ -f "$(git rev-parse --git-common-dir)/git-edit-state" ] && "$SELF" --abort >/dev/null 2>&1 </dev/null
	git reset -q --hard "$SB_TIP"
done
echo n > n.txt
_ST_RUN --commit --text "SB placed" --before="$SB_S" -- n.txt
_ST_EQ "a commit placed before it refuses" "$RC:$(git rev-parse HEAD)" "1:$SB_TIP"
_ST_OUT_HAS "naming the boundary, not the root" "Commit ${SB_S:0:7} is where this shallow clone's history ends"
rm -f n.txt
_ST_RUN_IN "--- ${SB_S:0:12}
SB U2 batch" -M --allow-pushed --text -
_ST_EQ "a records batch naming it refuses under --allow-pushed" "$RC:$(git rev-parse HEAD)" "1:$SB_TIP"
_ST_OUT_HAS "naming the boundary (records)" "Commit ${SB_S:0:7} is where this shallow clone's history ends"
_ST_RUN --exec --allow-pushed -- env 'GIT_SEQUENCE_EDITOR=sed -i.bak 1s/^pick/reword/' 'GIT_EDITOR=sed -i.bak 1s/^SB.U2$/SB-U2-exec/' git rebase -qi --root
_ST_EQ "an exec rebuilding it as a root refuses under --allow-pushed" "$RC:$(git rev-parse HEAD)" "1:$SB_TIP"
_ST_OUT_HAS "naming the boundary it takes off" "takes ${SB_S:0:7}, where this shallow clone's history ends, off work and brings in a root – cutting work off"
_ST_RUN --exec -- git commit -q --allow-empty -m "SB exec on top"
_ST_EQ "an exec adding on top lands" "$RC:$(git log -1 --format=%s):$(git rev-parse HEAD~3)" "0:SB exec on top:$SB_S"
git reset -q --hard "$SB_TIP"

# Deepened, the commit has its parent in view, and a rewrite keeps it
git fetch -q --unshallow 2>/dev/null
_ST_RUN -M --text="SB U2 reworded" "$SB_S"
SB_AT=$(git rev-parse HEAD~2)
_ST_EQ "once deepened, its reword lands on the parent it names" \
	"$RC:$(git log -1 --format=%s "$SB_AT"):$(git rev-parse "$SB_AT^")" "0:SB U2 reworded:$SB_P"
cd "$TMP/repo"
