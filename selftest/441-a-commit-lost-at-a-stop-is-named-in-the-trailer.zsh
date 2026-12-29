# A commit a resumed run left no copy of is named in its trailer, whatever took it off the branch:
# • `git commit --amend` at a conflict stop, which takes the step into the commit before it
#   – an edit's replay, a replant's and a land's alike, never called upstream's own there
# • Right after the edited commit too, whose copy that amend replaces, or commits made on top of it
# • A resolution leaving the step empty, while one `--skip` stepped over goes unnamed
# • One a drop leaves empty, with no stop or at one
# • Told only by how many where a new message leaves two subjects without a copy
_ST_SCENARIO "\e[1;96m[441] a commit lost at a stop is named in the trailer\e[0m"
local LS_L LS_WT LS_HOW
# Makes repo pz-<name>, its later commit bound to stop on `f` – on `main`, or on a forked `topic`
_S441_REPO () {
	# Args: <name> [<branch of the two to end on>]
	_ST_PZ_NEW "$1"
	_ST_PZ_C f 1 "LS base"
	if [ -n "$2" ]; then git checkout -q -b topic; else _ST_PZ_C f 2 "LS target"; fi
	_ST_PZ_C h 1 "LS next"
	_ST_PZ_C f 3 "LS later"
	LS_L=$(git rev-parse --short HEAD)
	_ST_PZ_C k 1 "LS end"
	[ -n "$2" ] || return 0
	git checkout -q main && _ST_PZ_C f 2 "LS upstream" && git checkout -q "$2"
}
# Resolves the stop on `f` to 3 and takes it into the commit before it, as an amend there does
_S441_AMEND () {
	# Args: <option of the amend>...
	LS_WT=$(_ST_PZ_WT)
	_ST_RESOLVE "$LS_WT" f 3
	git -C "${LS_WT:-$ST_NO_WT}" commit -q --amend "$@" 2>/dev/null
}
_S441_SUBJECTS () { git log --format=%s | tr '\n' '|'; }

_S441_REPO ls-edit
_ST_RUN "$(git rev-parse HEAD~3)"
_ST_RESOLVE "$(_ST_PZ_WT)" f 9
_ST_RUN --continue
_ST_EQ "an edit's replay stops" "$RC" "2"
_S441_AMEND --no-edit
_ST_RUN --continue
_ST_EQ "a step amended into the commit before it lands without its own" "$RC:$(_S441_SUBJECTS)" "0:LS end|LS next|LS target|LS base|"
_ST_OUT_HAS "its trailer naming that one" "^git-edit: ok – refs/heads/main moved .* – $LS_L (LS later) gone$"
_S441_REPO ls-count
_ST_RUN "$(git rev-parse HEAD~3)"
_ST_RESOLVE "$(_ST_PZ_WT)" f 9
_ST_RUN --continue
_S441_AMEND -m "LS next and later"
_ST_RUN --continue
_ST_EQ "amended under a new message it lands so" "$RC:$(_S441_SUBJECTS)" "0:LS end|LS next and later|LS target|LS base|"
_ST_OUT_HAS "its trailer telling how many" '^git-edit: ok – .* – 1 commit(s) gone$'
# Stopping right after the edited commit, amended at its pause or left with a commit on top
for LS_HOW in amended added; do
	_ST_PZ_NEW ls-next-$LS_HOW
	_ST_PZ_C f 1 "LS base" && _ST_PZ_C f 2 "LS target" && _ST_PZ_C f 3 "LS later" && LS_L=$(git rev-parse --short HEAD) && _ST_PZ_C k 1 "LS end"
	_ST_RUN "$(git rev-parse HEAD~2)"
	_ST_RESOLVE "$(_ST_PZ_WT)" f 9
	[ $LS_HOW = amended ] || git -C "${$(_ST_PZ_WT):-$ST_NO_WT}" commit -qm "LS added"
	_ST_RUN --continue
	_S441_AMEND --no-edit
	_ST_RUN --continue
	_ST_EQ "a stop right after the edited commit, $LS_HOW, lands so" "$RC:$(_S441_SUBJECTS)" \
		"0:LS end|${${(M)LS_HOW:#added}:+LS added|}LS target|LS base|"
	_ST_OUT_HAS "its trailer naming that one all the same" "^git-edit: ok – .* – $LS_L (LS later) gone$"
done
# A drop's stop, and a drop whose next commit nets to nothing without it
_S441_REPO ls-drop
_ST_RUN -d "$(git rev-parse HEAD~3)"
_S441_AMEND --no-edit
_ST_RUN --continue
_ST_EQ "a drop's step amended away lands without it" "$RC:$(_S441_SUBJECTS)" "0:LS end|LS next|LS base|"
_ST_OUT_HAS "its trailer naming that one, not the dropped" "^git-edit: ok – .* – $LS_L (LS later) gone$"
_ST_PZ_NEW ls-undone
_ST_PZ_C f 1 "LS base" && _ST_PZ_C f 2 "LS target" && _ST_PZ_C f 1 "LS undoing" && LS_L=$(git rev-parse --short HEAD) && _ST_PZ_C k 1 "LS end"
_ST_RUN -d "$(git rev-parse HEAD~2)"
_ST_EQ "one undoing the dropped goes with it" "$RC:$(_S441_SUBJECTS)" "0:LS end|LS base|"
_ST_OUT_HAS "the trailer naming it" "^git-edit: ok – .* – $LS_L (LS undoing) gone$"

_S441_REPO ls-onto topic
_ST_RUN --onto=main
_ST_EQ "a replant's replay stops" "$RC" "2"
_S441_AMEND --no-edit
_ST_RUN --continue
_ST_EQ "a replant lands without it too" "$RC:$(_S441_SUBJECTS)" "0:LS end|LS next|LS upstream|LS base|"
_ST_OUT_HAS "its trailer naming it" "^git-edit: ok – refs/heads/topic moved .* – $LS_L (LS later) gone$"
_ST_OUT_HAS "the summary telling where it went" '^1 commit(s) went into the commit before their stop, amended there by hand:$'
_ST_OUT_HAS "by name" "^  $LS_L LS later$"
_ST_OUT_LACKS "never as the upstream's" 'already upstream'
# A replant stopping at two commits in a row, a third one the upstream's already
_ST_PZ_NEW ls-two
_ST_PZ_C f 1 "LS base" && _ST_PZ_C g 1 "LS base too" && git checkout -q -b topic
_ST_PZ_C g 3 "LS first" && _ST_PZ_C f 3 "LS later" && LS_L=$(git rev-parse --short HEAD) && _ST_PZ_C d 1 "LS held" && _ST_PZ_C k 1 "LS end"
git checkout -q main && _ST_PZ_C f 2 "LS upstream" && _ST_PZ_C g 2 "LS upstream too" && _ST_PZ_C d 1 "LS holding" && git checkout -q topic
_ST_RUN --onto=main
_ST_RESOLVE "$(_ST_PZ_WT)" g 3
_ST_RUN --continue
_S441_AMEND --no-edit
_ST_RUN --continue
_ST_EQ "one amended into a commit that stopped itself lands so" "$RC:$(_S441_SUBJECTS)" \
	"0:LS end|LS first|LS holding|LS upstream too|LS upstream|LS base too|LS base|"
_ST_OUT_HAS "the trailer naming the one gone, not the one amended" "^git-edit: ok – .* – $LS_L (LS later) gone$"
_ST_OUT_HAS "the upstream's own counted apart" '^1 commit(s) were dropped as already upstream\.$'
_ST_OUT_LACKS "none as skipped" 'were skipped'
_S441_REPO ls-empty topic
_ST_RUN --onto=main
_ST_RESOLVE "$(_ST_PZ_WT)" f 2
_ST_RUN --continue
_ST_EQ "a resolution leaving its step empty lands without it" "$RC:$(_S441_SUBJECTS)" "0:LS end|LS next|LS upstream|LS base|"
_ST_OUT_HAS "the trailer naming that one as well" "^git-edit: ok – .* – $LS_L (LS later) gone$"
_S441_REPO ls-skip topic
_ST_RUN --onto=main
_ST_RUN --skip
_ST_EQ "one skipped lands the rest" "$RC:$(_S441_SUBJECTS)" "0:LS end|LS next|LS upstream|LS base|"
_ST_OUT_HAS "counted" '^1 commit(s) were skipped\.$'
_ST_OUT_HAS "while the trailer, as asked, names none" '^git-edit: ok – refs/heads/topic moved [0-9a-f]* → [0-9a-f]*$'

_S441_REPO ls-land main
_ST_RUN --land=topic
_ST_EQ "a land's replay stops" "$RC" "2"
_S441_AMEND --no-edit
_ST_RUN --continue
_ST_EQ "a land lands its change inside the commit before it" "$RC:$(_S441_SUBJECTS):$(<f)" "0:LS end|LS next|LS upstream|LS base|:3"
_ST_OUT_HAS "naming it" "^git-edit: ok – refs/heads/main moved .* – $LS_L (LS later) gone$"
_ST_OUT_LACKS "never as left on the branch alone, nor as on main before" 'landed nowhere\|on topic alone\|already on main'
unfunction _S441_REPO _S441_AMEND _S441_SUBJECTS
cd "$TMP/repo"
