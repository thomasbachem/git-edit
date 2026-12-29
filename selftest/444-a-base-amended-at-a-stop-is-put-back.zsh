# A replant's or land's first stop, where `git commit --amend` goes into the target's own commit:
# • Refused before anything lands, the target's commit never rewritten nor the step's lost
# • The command it names puts that commit back, and the resume then lands or skips the step
# • A later stop's amend goes into a commit of the replay, which lands
# • A worktree reset elsewhere is refused with the run again alone, no such command mending it
_ST_SCENARIO "\e[1;96m[444] a base amended at a stop is put back\e[0m"
local BA_WT BA_M BA_T BA_HOW BA_CMD
# Makes repo pz-<name>, its `topic` bound to stop at its first commit and, asked to, its second
_S444_REPO () {
	# Args: <name> <branch to end on> [<content of the second commit's `g`>]
	_ST_PZ_NEW "$1"
	_ST_PZ_C f 1 "BA base" && _ST_PZ_C g 1 "BA base too" && git checkout -q -b topic
	_ST_PZ_C f 3 "BA first" && _ST_PZ_C "${${3:+g}:-k}" "${3:-1}" "BA second"
	BA_T=$(git rev-parse HEAD)
	git checkout -q main && _ST_PZ_C g 2 "BA upstream too" && _ST_PZ_C f 2 "BA upstream"
	BA_M=$(git rev-parse HEAD)
	git checkout -q "$2"
}
# Resolves the stop on <file> to 3 and amends the commit before it
_S444_AMEND () {
	# Args: <file>
	BA_WT=$(_ST_PZ_WT)
	_ST_RESOLVE "$BA_WT" "$1" 3
	git -C "${BA_WT:-$ST_NO_WT}" commit -q --amend --no-edit 2>/dev/null
}

for BA_HOW in onto land skip; do
	if [ $BA_HOW = onto ]; then
		_S444_REPO ba-$BA_HOW topic
		_ST_RUN --onto=main
	else
		_S444_REPO ba-$BA_HOW main
		_ST_RUN --land=topic
	fi
	_S444_AMEND f
	_ST_RUN --continue
	_ST_EQ "$BA_HOW: a target's commit amended at the stop lands nothing" "$RC:$(git rev-parse main):$(git rev-parse topic)" "1:$BA_M:$BA_T"
	_ST_OUT_HAS "the trailer naming that commit" \
		"^git-edit: error – The amend at this stop went into main's own ${BA_M:0:7} (BA upstream), .* – nothing was applied$"
	BA_CMD="git -C $BA_WT reset --soft ${BA_M:0:12}"
	_ST_OUT_HAS "and the command that puts it back" "what the amend took staged for the step: $BA_CMD$"
	eval "$BA_CMD"
	if [ $BA_HOW = skip ]; then
		_ST_RUN --skip
		_ST_EQ "after which the step skips" "$RC:$(git log --format=%s main | head -2 | tr '\n' '|')" "0:BA second|BA upstream|"
	else
		_ST_RUN --continue
		_ST_EQ "after which every commit lands" "$RC:$(git log --format=%s | head -3 | tr '\n' '|'):$(git show HEAD:f)" "0:BA second|BA first|BA upstream|:3"
		_ST_OUT_LACKS "none gone" ') gone'
	fi
	_ST_EQ "on the target's commit as it was" "$(git merge-base HEAD "$BA_M")" "$BA_M"
done

_S444_REPO ba-later main 3
_ST_RUN --land=topic
_ST_RESOLVE "$(_ST_PZ_WT)" f 3
_ST_RUN --continue
_S444_AMEND g
_ST_RUN --continue
_ST_EQ "an amend at the second stop lands in the first's commit" "$RC:$(git log --format=%s | head -2 | tr '\n' '|')" "0:BA first|BA upstream|"
_ST_OUT_HAS "the trailer naming the one gone" ' (BA second) gone$'

_S444_REPO ba-reset main
_ST_RUN --land=topic
BA_WT=$(_ST_PZ_WT)
git -C "${BA_WT:-$ST_NO_WT}" reset -q --hard "$BA_M~2"
_ST_RUN --continue
_ST_EQ "a worktree reset below the target lands nothing" "$RC:$(git rev-parse main)" "1:$BA_M"
_ST_OUT_HAS "offering the run again" "then run it again: git edit --land=topic$"
_ST_OUT_LACKS "no command to put a commit back" 'reset --soft'
unfunction _S444_REPO _S444_AMEND
cd "$TMP/repo"
