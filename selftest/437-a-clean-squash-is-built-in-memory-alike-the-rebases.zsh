# A clean squash is built in memory, commit for commit what the rebase builds:
# • Markers above their target and between other commits, several targets in one run, their messages
# • Commits named by hand, a message given, and a target newer than the commits it takes in
# • The rebase still there for a conflict, `-m`'s editor, commits left empty and attributes,
#   and for many commits squashed over few
_ST_SCENARIO "\e[1;96m[437] a clean squash is built in memory, alike the rebase's\e[0m"
local SM_K SM_HOW SM_TIP SM_MEM=rebase SM_WAY
local -a SM_C SM_ARGS
[[ "$(LC_ALL=C git replay -h 2>&1)" == *"--advance"* ]] && SM_MEM=memory
# Puts into `SM_HOW` which way the last run built its squash
_SM_HOW () {
	SM_HOW=none
	grep -q ' squashed in memory$' <<<"$OUT" && SM_HOW=memory
	grep -q ' # -> reorder+' <<<"$OUT" && SM_HOW=rebase
	return 0
}
# Makes a repo with commits `SM a` to `SM e`, each changing a line of `f` and a file of its own
_SM_NEW () {
	# Args: <repo name>
	local -i I
	local N
	_ST_PZ_NEW "$1"
	print -l {1..40} > f && git add f && git commit -qm "SM base"
	SM_C=()
	for I in 1 2 3 4 5; do
		N=${${(s::)${:-abcde}}[I]}
		sed "$(( I * 7 ))s/\$/ $N/" f > f.n && mv f.n f && print $N > $N && git add . && \
			printf 'SM %s\n\nBody %s\n' $N $N | git commit -q -F - --author="A$I <a$I@x.invalid>" --date="@$(( 1600000000 + I )) +0$(( I ))00"
		SM_C+=("$(git rev-parse HEAD)")
	done
}
# Commits <message> changing line <n> of `f` and file <name>
_SM_FIX () {
	# Args: <message> <n> <name>
	sed "$2s/\$/ $3/" f > f.n && mv f.n f && print "$3 more" >> "$3" && git add . && git commit -qm "$1"
}
for SM_K in tip between several messages named text newer many; do
	_SM_NEW sm-$SM_K
	SM_ARGS=(-s=auto HEAD) SM_WAY=$SM_MEM
	case $SM_K in
		tip)       _SM_FIX "fixup! SM b" 14 b ;;
		between)   _SM_FIX "fixup! SM b" 14 b && _ST_PZ_C z z "SM z" && SM_ARGS=(-s=auto HEAD~1) ;;
		several)   for SM_HOW in {1..5}; do _ST_PZ_C z$SM_HOW z "SM z$SM_HOW"; done; _SM_FIX "fixup! SM b" 14 b && _SM_FIX "fixup! SM d" 28 d && _ST_PZ_C z z "SM z" && _SM_FIX "fixup! SM b" 14 b
			SM_ARGS=(-s=auto HEAD~3 HEAD~2 HEAD) ;;
		messages)  _SM_FIX $'amend! SM b\n\nSM b amended\n\nNew body' 14 b && _SM_FIX $'squash! SM d\n\nAdded body' 28 d
			SM_ARGS=(-s=auto HEAD~1 HEAD) ;;
		named)     SM_ARGS=("-s=${SM_C[1]}" "${SM_C[3]}" "${SM_C[5]}" -y) ;;
		text)      SM_ARGS=("-s=${SM_C[2]}" "${SM_C[4]}" -y --text $'SM b+d\n\n# kept') ;;
		newer)     for SM_HOW in {1..5}; do _ST_PZ_C z$SM_HOW z "SM z$SM_HOW"; done
			SM_ARGS=("-s=${SM_C[4]}" "${SM_C[1]}" "${SM_C[2]}" "${SM_C[5]}" -y) ;;
		many)      for SM_HOW in a b c d; do _SM_FIX "fixup! SM $SM_HOW" 40 $SM_HOW; done; SM_ARGS=(-s=auto HEAD~4..HEAD) SM_WAY=rebase ;;
	esac
	SM_TIP=$(git rev-parse HEAD)
	_ST_RUN "${SM_ARGS[@]}"
	_SM_HOW
	_ST_EQ "a clean squash lands${${SM_K:#many}:+, built in memory} – $SM_K" "$RC:$SM_HOW" "0:$SM_WAY"
	_ST_EQ "the tip's content as it was – $SM_K" "$(git rev-parse 'HEAD^{tree}')" "$(git rev-parse "$SM_TIP^{tree}")"
	git log --date=raw --format='%T %an <%ae> %ad%n%B' > "$TMP/sm-new"
	git update-ref refs/heads/main "$SM_TIP"
	GIT_EDIT_NO_REPLAY=1 _ST_RUN "${SM_ARGS[@]}"
	_SM_HOW
	git log --date=raw --format='%T %an <%ae> %ad%n%B' > "$TMP/sm-old"
	_ST_EQ "GIT_EDIT_NO_REPLAY keeps the rebase – $SM_K" "$RC:$SM_HOW" "0:rebase"
	_ST_CHECK "which builds the same commits – $SM_K" cmp "$TMP/sm-new" "$TMP/sm-old"
done
# Into the root, and a failing check's pause, its resume landing what was built
_SM_NEW sm-root
sed "1s/\$/ a/" f > f.n && mv f.n f && git commit -qam "fixup! SM base"
_ST_RUN -s=auto HEAD --verify="test -e '$TMP/sm-gate'"
_SM_HOW
_ST_EQ "a squash into the root pauses at a failing check" "$RC:$SM_HOW" "2:$SM_MEM"
: > "$TMP/sm-gate"
_ST_RUN --continue
_ST_EQ "its resume lands" "$RC:$(git rev-list --count HEAD):$(git show "$(git rev-list --max-parents=0 HEAD):f" | head -1)" "0:6:1 a"

# What needs the rebase gets it
_ST_PZ_NEW sm-cf
_ST_PZ_C a a1 "SC a" && _ST_PZ_C a a2 "SC b" && _ST_PZ_C a a3 "fixup! SC a"
_ST_RUN -s=auto HEAD
_SM_HOW
_ST_EQ "a conflicting squash pauses in the rebase" "$RC:$SM_HOW" "2:rebase"
_ST_RUN --abort
_ST_PZ_NEW sm-off
_ST_PZ_C k k "SO base" && _ST_PZ_C a a1 "SO a" && _ST_PZ_C b b1 "SO b" && git rm -q a && git commit -qm "fixup! SO a"
_ST_RUN -s=auto HEAD
_SM_HOW
_ST_EQ "commits cancelling out stay as one empty commit" "$RC:$SM_HOW:$(git log --format=%s | tr '\n' '|')" "0:rebase:SO b|SO a|SO base|"
_ST_OUT_HAS "saying so" "cancel each other out"
# Changes put back and forth, which leave two others empty with the tip as it was
_ST_PZ_NEW sm-em
_ST_PZ_C k k "SE base" && _ST_PZ_C a x "SE a" && _ST_PZ_C a y "SE b" && _ST_PZ_C a x "SE c" && _ST_PZ_C a y "fixup! SE a" && _ST_PZ_C a x "SE d"
_ST_RUN -s=auto HEAD~1
_SM_HOW
_ST_EQ "one leaving others empty drops them by the rebase" "$RC:$SM_HOW:$(git log --format=%s | tr '\n' '|')" "0:rebase:SE c|SE a|SE base|"
_ST_OUT_HAS "naming how many" "2 commit(s) left empty by the squash were dropped"
_SM_NEW sm-attr
print 'zz text' > .gitattributes && git add . && git commit -qm "fixup! SM b"
_ST_RUN -s=auto HEAD
_SM_HOW
_ST_EQ "one changing attributes lands by the rebase" "$RC:$SM_HOW" "0:rebase"
_SM_NEW sm-m
printf '#!/bin/sh\nprintf "SM edited\\n" > "$1"\n' > "$TMP/sm-ed" && chmod +x "$TMP/sm-ed"
_ST_TTY "GIT_EDITOR=$TMP/sm-ed" -- "-s=${SM_C[2]}" "${SM_C[4]}" -m -y
_SM_HOW
_ST_EQ "as does one opening an editor" "$RC:$SM_HOW:$(git log --format=%s | tr '\n' '|')" "0:rebase:SM e|SM c|SM edited|SM a|SM base|"
cd "$TMP/repo"
