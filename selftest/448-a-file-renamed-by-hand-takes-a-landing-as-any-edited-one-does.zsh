# A file renamed by hand before a landing brings that rename takes it as any edited file does,
# staged or not, though the landing's old tip knows it under its old name alone:
# • Edits apart from what landed merge onto it, none at all leaving the file as it landed
# • Edits on the landed lines stay, on record through later landings, a rename and an undo
#   – committed whole, they are refused with a merge that runs, however much landed since
# • So are edits in a file renamed by case alone, by hand or not, where that leaves one file
# • A commit of part of it names the rest as its caller's later edits,
#   one of lines it lacks merging in
# • One holding little of it is a file of the caller's own, kept and named as such
_ST_SCENARIO "\e[1;96m[448] a file renamed by hand takes a landing as any edited one does\e[0m"
local HR_HOW HR_MERGE HR_AT HR_STATUS='[Ll]eft unbrought by a run.s sync.*: new' HR_KEPT='Uncommitted edits conflict with what landed.*: new$'
# Prints 40 lines, each <line>=<text> in place of its own
_S448_BODY () {
	# Args: <line>=<text>...
	local -a L=({1..40})
	local E
	for E in "$@"; do L[${E%%=*}]=${E#*=}; done
	print -l -- "${L[@]}"
}
# Makes a repo whose `topic` renames `old` to `new` and changes lines 30 and 32, `main`'s checkout
# renaming it by hand, its own <line>=<text> edits unstaged, past a bare `git mv`, staged or both
_S448_NEW () {
	# Args: <name> <unstaged|git-mv|staged|both> [<line>=<text>...]
	_ST_PZ_NEW "$1"
	_S448_BODY > old && git add old && git commit -qm "HR base"
	git checkout -q -b topic && git mv old new && _S448_BODY 30=landed 32=landed > new && git commit -qam "HR rename"
	git checkout -q -b topic2 && _S448_BODY 30=landed 32=landed 12=later > new && git commit -qam "HR later"
	git checkout -q -b topic3 topic && git mv new newer && git commit -qm "HR rename again"
	git checkout -q -b topic4 topic && print -l -- x{1..25} {26..29} landed 31 landed {33..40} > new && git commit -qam "HR rewrite"
	git checkout -q main
	if [ "$2" = unstaged ]; then mv old new; else git mv old new; fi
	[ "$2" = both ] && _S448_BODY 20=staged > new && git add new
	_S448_BODY "${@:3}" > new
	[ "$2" = staged ] && git add new
	return 0
}
# Puts into `HR_MERGE` the merge the last run's refusal names
_S448_MERGE () {
	HR_MERGE=${${(M)${(f)OUT}:#*markers and all, with: *}#*markers and all, with: }
	HR_MERGE=${HR_MERGE%% – resolve*}
}
# Lands <branch> as another session
_S448_LAND () {
	# Args: <branch>
	GIT_EDIT_ACTOR=hr-peer _ST_RUN --land="$1"
}

for HR_HOW in unstaged git-mv staged; do
	_S448_NEW "hr1-$HR_HOW" $HR_HOW 5=mine
	_S448_LAND topic
	_ST_EQ "$HR_HOW edits apart from what landed merge onto it" "$RC:$(<new)" "0:$(_S448_BODY 5=mine 30=landed 32=landed)"
	_ST_OUT_HAS "and are named so" 'Uncommitted edits merged onto what landed: new$'

	_S448_NEW "hr2-$HR_HOW" $HR_HOW 30=mine
	_S448_LAND topic
	_ST_EQ "$HR_HOW edits on the landed line stay" "$RC:$(<new)" "0:$(_S448_BODY 30=mine)"
	_ST_OUT_HAS "named as conflicting" "$HR_KEPT"
	_S448_LAND topic2
	_ST_OUT_HAS "and again once another landing changed the file" "$HR_KEPT"
	_ST_RUN --commit --text "HR mine" -- new
	_ST_EQ "committed whole, they are refused" "$RC:$(git show HEAD:new | sed -n 30p)" "1:landed"
	_S448_MERGE
	_ST_RUN --status
	_ST_OUT_HAS "--status telling it from its sync" "$HR_STATUS"
	eval "$HR_MERGE"
	_ST_EQ "the merge named running, one conflict its result" "$?:$(grep -c '^<<<<<<<' new):$(sed -n 12p new)" "1:1:later"
	_S448_BODY 30="landed mine" 32=landed 12=later > new
	_ST_RUN --status
	_ST_OUT_LACKS "and no more once merged by hand" "$HR_STATUS"
	[ $HR_HOW = staged ] && git add new
	_ST_RUN --commit --text "HR mine" -- new
	_ST_EQ "merged by hand, they land" "$RC:$(git show HEAD:new | sed -n 30p)" "0:landed mine"
done

_S448_NEW hr3 unstaged
_S448_LAND topic
_ST_EQ "one renamed alone is as it landed" "$RC:$(git status --porcelain):$(<new)" "0::$(_S448_BODY 30=landed 32=landed)"

_S448_NEW hr4 unstaged 30=mine
_S448_LAND topic
GIT_EDIT_ACTOR=hr-peer _ST_RUN --undo
_ST_EQ "an undo of the landing takes the edits back to the old name" "$RC:$([ -e new ] && print there):$(<old)" "0::$(_S448_BODY 30=mine)"

_S448_NEW hr5 unstaged 30=mine
_S448_LAND topic
_S448_LAND topic3
_ST_OUT_HAS "a landing renaming it again leaves them conflicting" 'conflict with what landed.*: new → newer$'

_S448_NEW hr6 both 5=mine 20=staged
HR_AT=$(git rev-parse --short=12 HEAD)
_S448_LAND topic
_ST_RUN --commit --text "HR mine" -- new
_ST_OUT_HAS "staged and unstaged both, the refusal names the carry alone" "Merge your edits onto what landed with 'git edit --carry=$HR_AT', then"
_ST_RUN --carry="$HR_AT"
_ST_EQ "which takes what landed into the file" "$RC:$(<new)" "0:$(_S448_BODY 5=mine 20=staged 30=landed 32=landed)"

_ST_PZ_NEW hr7
_S448_BODY > old && git add old && git commit -qm "HR base"
mv old new && _S448_BODY 5=mine 30=part > new
_S448_BODY 30=part > "$TMP/hr7-part"
_ST_RUN --commit --text "HR part" --rm=old --put "new=$TMP/hr7-part"
_ST_EQ "a commit of part of it keeps the rest" "$RC:$(<new)" "0:$(_S448_BODY 5=mine 30=part)"
_ST_OUT_HAS "named as later edits" 'Files you committed keep your later edits, now changes to what landed: new$'

_ST_PZ_NEW hr9
_S448_BODY > old && git add old && git commit -qm "HR base"
mv old new && _S448_BODY 5=mine > new
_ST_RUN --commit --text "HR part" --rm=old --put "new=$TMP/hr7-part"
_ST_EQ "a commit of lines the file lacks merges them in" "$RC:$(<new)" "0:$(_S448_BODY 5=mine 30=part)"

_ST_PZ_NEW hr10
_S448_BODY > old && git add old && git commit -qm "HR base"
git mv old new && _S448_BODY 30=part > new
_ST_RUN --commit --text "HR part" --rm=old --put "new=$TMP/hr7-part"
_ST_EQ "one past a bare git mv, committed by an input as it is, leaves nothing staged" "$RC:$(git status --porcelain)" "0:"

for HR_HOW in unstaged staged; do
	_S448_NEW "hr8-$HR_HOW" $HR_HOW
	print -l -- one two three > new
	[ $HR_HOW = staged ] && git add new
	_S448_LAND topic
	_ST_EQ "an unrelated $HR_HOW file at the new name stays" "$RC:$(<new)" "0:$(print -l -- one two three)"
	_ST_OUT_HAS "named as a file of its own" '\(Files stood where the landing put its own .*: new\|new – you staged your own version where the landing put one\)$'
done

_S448_NEW hr11 unstaged 30=mine
_S448_LAND topic
_S448_LAND topic4
_ST_RUN --commit --text "HR mine" -- new
_S448_MERGE
eval "$HR_MERGE"
_ST_EQ "a file mostly rewritten since still merges as the refusal names it" "$RC:$?:$(grep -c '^<<<<<<<' new):$(head -1 new)" "1:1:1:x1"

if [ -e "$TMP/HR7-PART" ]; then
	for HR_HOW in unrenamed unstaged git-mv; do
		_ST_PZ_NEW "hr12-$HR_HOW"
		_S448_BODY > Case.txt && { print -l {1..90}; printf 'a\0b' } > Bin.dat && git add -A && git commit -qm "HR base"
		git checkout -q -b topic && git mv Case.txt c && git mv c case.txt && git mv Bin.dat b && git mv b bin.dat
		_S448_BODY 30=landed > case.txt && { print -l {1..90}; printf 'a\0landed' } > bin.dat && git commit -qam "HR rename" && git checkout -q main
		case $HR_HOW in
			unstaged) mv Case.txt c && mv c case.txt && mv Bin.dat b && mv b bin.dat ;;
			git-mv) git mv Case.txt c && git mv c case.txt && git mv Bin.dat b && git mv b bin.dat ;;
		esac
		_S448_BODY 30=mine > case.txt && { print -l {1..90}; printf 'a\0mine' } > bin.dat
		_S448_LAND topic
		_ST_RUN --commit --text "HR mine" -- case.txt
		_ST_EQ "edits kept through a case-only rename, $HR_HOW, are refused" "$RC:$(git show HEAD:case.txt | sed -n 30p)" "1:landed"
		_ST_RUN --commit --text "HR mine" -- bin.dat
		_ST_EQ "a binary's as well" "$RC:$(git show HEAD:bin.dat | tail -1 | tr '\0' ' ')" "1:a landed"
	done
fi
