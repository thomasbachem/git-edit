# Several runs made on a scratch branch reach theirs as one move, by the recipe `-h several` prints:
# • Its commands run as printed, around a fold, an edit with its stop, a reword and a move
#   – the branch untouched till they land, a cut tag followed and one `--undo` taking all back
# • Where the branch moved meanwhile, the run the refusal names carries that on top
# • `--land` of such a branch refuses, pointing there – one of a branch
#   that rewrote nothing it began on gets no such pointer
_ST_SCENARIO "\e[1;96m[440] several runs land as one by the recipe\e[0m"
local SV_DIR=$TMP/series SV_MAIN SV_STEP SV_WT TIP NEW
local -a SV_STEPS
# Runs step <n> the recipe prints, its trailing comment off, into `OUT` and `RC`
_S440_STEP () {
	# Args: <n>
	OUT=$(eval "${${SV_STEPS[$1]%%     \#*}/#git edit /${(q)SELF} } 2>&1")
	RC=$?
}
# Runs `git edit <arg>...` on the scratch branch
_S440_SERIES () {
	OUT=$(cd "$SV_DIR" && GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" "$@" </dev/null 2>&1)
	RC=$?
}
# Names the scratch branch's commit <subject>
_S440_AT () {
	# Args: <subject>
	git -C "$SV_DIR" log -1 --format=%H --grep="^$1\$"
}

_ST_PZ_NEW sv
print -l {1..9} > f && git add f && git commit -qm "SV base"
sed -i.b 's/^2$/two/' f && rm f.b && git commit -qam "SV one"
_ST_PZ_C g g "SV two" && git tag cut-sv && _ST_PZ_C h h "SV three" && _ST_PZ_C i i "SV four"
git config --add edit.followTag 'cut-*'
SV_MAIN=$(git rev-parse HEAD)
_ST_RUN -h several
SV_STEPS=("${(@f)$(grep -E '^  (TIP=|NEW=|git )' <<<"$OUT" | sed 's/^  //')}")
_ST_EQ "the recipe prints its steps" "${#SV_STEPS}:${SV_STEPS[6]%%     *}" '6:git edit --exec --base=$TIP -- git reset -q --hard $NEW'
TIP=$(git rev-parse main)
_S440_STEP 2
_ST_EQ "the scratch branch starts at the tip" "$RC:$(git -C "$SV_DIR" rev-parse series)" "0:$SV_MAIN"
sed -i.b 's/^8$/eight/' "$SV_DIR/f" && rm "$SV_DIR/f.b"
_S440_SERIES --no-verify --amend-into="$(_S440_AT "SV one")" --whole -- f
_ST_EQ "a fold lands on it" "$RC:$(git -C "$SV_DIR" show "$(_S440_AT "SV one"):f" | grep -c eight)" "0:1"
_S440_SERIES --no-verify "$(_S440_AT "SV two")"
SV_WT=$(_ST_PZ_WT)
print g2 > "${SV_WT:-$ST_NO_WT}/g"
_S440_SERIES --continue
_ST_EQ "an edit past its stop" "$RC:$(git -C "$SV_DIR" show "$(_S440_AT "SV two"):g")" "0:g2"
_S440_SERIES --no-verify -M --text="SV three, reworded" "$(_S440_AT "SV three")"
_S440_SERIES --no-verify --move="$(_S440_AT "SV four")" --before="$(_S440_AT "SV three, reworded")"
_ST_EQ "a reword and a move" "$RC:$(git -C "$SV_DIR" log --reverse --format=%s | tr '\n' '|')" "0:SV base|SV one|SV two|SV four|SV three, reworded|"
_ST_EQ "the branch untouched meanwhile, its cut too" "$(git rev-parse main):$(git log -1 --format=%s cut-sv)" "$SV_MAIN:SV two"

# A land of it, which takes its commits for copies
_ST_RUN --land=series
_ST_EQ "a land refuses it" "$RC:$(git rev-parse main)" "1:$SV_MAIN"
_ST_OUT_HAS "pointing at the recipe" "^  series began on ${SV_MAIN:0:7}, which it rewrote – to give main that rewrite, .*: git edit -h several\$"

NEW=$(git rev-parse series)
_S440_STEP 5
_ST_EQ "the scratch branch goes first" "$RC:$([ -e "$SV_DIR" ] && print there):$(git branch --list series)" "0::"
_S440_STEP 6
_ST_EQ "the series lands as one move" "$RC:$(git rev-parse main):$(git log -g --format=%gs main | grep -c 'git edit: ')" "0:$NEW:1"
_ST_OUT_HAS "saying what it changed" "^Replaced 4 commit(s): 1 the same, 2 changed, 1 in message or author alone, none gone, their order changed at 1 place(s)\$"
_ST_EQ "the cut following" "$(git log -1 --format=%s cut-sv):$(git show cut-sv:g):$(git merge-base --is-ancestor cut-sv main && print on)" "SV two:g2:on"
_ST_RUN --undo
_ST_EQ "one undo takes all of it back" "$RC:$(git rev-parse main):$(git log -1 --format=%s cut-sv)" "0:$SV_MAIN:SV two"

# The branch moved while the series was made
_ST_PZ_C p p "SV peer"
_S440_STEP 6
_ST_EQ "a branch moved meanwhile refuses" "$RC:$(git log -1 --format=%s main)" "1:SV peer"
SV_STEP=$(sed -n 's/^ *\(git edit --exec --base=.*\)$/\1/p' <<<"$OUT" | head -1)
OUT=$(eval "${${SV_STEP/<your history>/$NEW}/#git edit /${(q)SELF} } 2>&1")
_ST_EQ "the run it names carries that on top" "$(git log -2 --format=%s main | tr '\n' '|'):$(git rev-parse main~1)" "SV peer|SV three, reworded|:$NEW"

# A branch whose own commit the target took and reworded
git switch -q -c side && _ST_PZ_C s s "SV side" && _ST_PZ_C t t "SV side two" && git switch -q main
git cherry-pick side~1 >/dev/null 2>&1
_ST_RUN -M --text="SV side, taken" HEAD
_ST_RUN --land=side
_ST_EQ "a land of other copies refuses too" "$RC" "1"
_ST_OUT_HAS "as copies" "look like copies of commits main holds"
_ST_OUT_LACKS "with no pointer at the recipe" "which it rewrote"
