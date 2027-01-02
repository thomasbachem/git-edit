# Past the nearest commits, the walk above a failed check asks the tip, then halves what is left:
# • One far up is found in a few checks, told apart from one with every commit below it checked
# • A tip failing as well ends it there, and a budget running out says what stays unchecked
_ST_SCENARIO "\e[1;96m[450] a failed check finds what heals it far above\e[0m"
local FH_BASE FH_RUNS=$TMP/fh-runs FH_I
# The check fails from the fold on until the commit adding `heal`, logging each commit it runs at
printf '#!/bin/sh\ngit log -1 --format=%%s >> "%s"\ngrep -q USE app.txt || exit 0\n[ -f slow.txt ] && sleep 5.2\ntest -f heal.txt\n' "$FH_RUNS" > "$TMP/fh.sh"
chmod +x "$TMP/fh.sh"
_FH_SPAN () {
	# Args: <commits> <the one healing it, 0 for none> [<the one slowing it>]
	_ST_PZ_NEW fh
	_ST_PZ_C app.txt app "FH base"
	FH_BASE=$(git rev-parse HEAD)
	for (( FH_I = 1; FH_I <= $1; FH_I++ )); do
		(( FH_I == $2 )) && print heal > heal.txt && git add heal.txt
		(( FH_I == ${3:-0} )) && print slow > slow.txt && git add slow.txt
		_ST_PZ_C "n$FH_I.txt" "$FH_I" "FH $FH_I"
	done
	print USE > app.txt && git add app.txt
	: > "$FH_RUNS"
}
# Lists the commits checked above the fold, past the runs at it and at the one it replaces
_FH_WALKED () { sed -n 's/^FH \([0-9]*\)$/\1/p' "$FH_RUNS" | tr '\n' ' '; }
_FH_SPAN 20 13
_ST_RUN --amend-into="$FH_BASE" --verify="$TMP/fh.sh" -- app.txt
_ST_EQ "a fold failing its check pauses" "$RC" "2"
_ST_EQ "the walk asks the nearest, the tip, then halves" "$(_FH_WALKED)" "1 2 4 20 12 16 14 13 "
_ST_OUT_HAS "finding the commit that heals it" '^  green again: [0-9a-f]* FH 13$'
_ST_OUT_HAS "saying how many below it went unchecked" 'failing still at the one before .* 8 below it unchecked'
_ST_RUN --abort
_FH_SPAN 20 3
_ST_RUN --amend-into="$FH_BASE" --verify="$TMP/fh.sh" -- app.txt
_ST_EQ "one near is found without the tip" "$(_FH_WALKED)" "1 2 4 3 "
_ST_OUT_HAS "as the first, each below it checked" '^  first green: [0-9a-f]* FH 3$'
_ST_RUN --abort
_FH_SPAN 20 0
_ST_RUN --amend-into="$FH_BASE" --verify="$TMP/fh.sh" -- app.txt
_ST_EQ "a tip failing too ends the walk" "$(_FH_WALKED)" "1 2 4 20 "
_ST_OUT_HAS "said as such" '^The tip fails it too, and so does every other commit checked above it – 4 of 20$'
_ST_OUT_LACKS "naming no cure" 'green'
_ST_RUN --abort
_FH_SPAN 3 0
_ST_RUN --amend-into="$FH_BASE" --verify="$TMP/fh.sh" -- app.txt
_ST_OUT_HAS "none passing is said of all only where all were checked" '^No commit above it passes either – all 3 checked$'
_ST_RUN --abort
# Nothing above a failing tip to ask
_FH_SPAN 2 0
_ST_RUN --amend-into="$(git rev-parse HEAD)" --verify="$TMP/fh.sh" -- app.txt
_ST_EQ "a fold into the tip failing its check pauses" "$RC" "2"
_ST_OUT_LACKS "with nothing said of any above" 'above it'
_ST_RUN --abort
# A side branch merged above never held what fails, so passing there heals nothing
_ST_PZ_NEW fh
_ST_PZ_C app.txt app "FH base" && git checkout -q -b side
_ST_PZ_C s1.txt s "FH side 1" && _ST_PZ_C s2.txt s "FH side 2" && git checkout -q main
_ST_PZ_C n1.txt n "FH 1" && _ST_PZ_C n2.txt n "FH 2" && git merge -q --no-edit side && _ST_PZ_C n3.txt n "FH 3"
cat > "$TMP/fh-todo.sh" <<'SH'
#!/bin/sh
awk '{ print } /^pick .* FH 1$/ { print "exec echo USE > app.txt && git commit -q -a --amend --no-edit" }' "$1" > "$1.new" && mv "$1.new" "$1"
SH
chmod +x "$TMP/fh-todo.sh"
_ST_RUN --exec --verify="$TMP/fh.sh" -- env GIT_SEQUENCE_EDITOR="$TMP/fh-todo.sh" git rebase -q -i --rebase-merges HEAD~4
_ST_EQ "one failing below a merge refuses" "$RC" "1"
_ST_OUT_HAS "at the commit holding it" '^  failing: [0-9a-f]* FH 1$'
_ST_OUT_LACKS "naming no commit of the side as its cure" 'green'
_ST_OUT_HAS "as none above holding it passes" 'passes either\|tip fails it too'
# The budget spent at the tip, which passes, then at the nearest, which fails
git config --global edit.verifyBudget 5
_FH_SPAN 7 7 7
_ST_RUN --amend-into="$FH_BASE" --verify="$TMP/fh.sh" -- app.txt
_ST_OUT_HAS "a budget out past a passing tip says by when" 'by this commit at the latest – 3 below it unchecked, as the walk budget ran out:$'
_ST_OUT_HAS "naming the tip" '^  green by: [0-9a-f]* FH 7$'
_ST_RUN --abort
_FH_SPAN 7 0 1
_ST_RUN --amend-into="$FH_BASE" --verify="$TMP/fh.sh" -- app.txt
_ST_OUT_HAS "and out past a failing one how many it never asked" '^None of the 1 commit(s) checked above it passes either – 6 more unchecked, as the walk budget ran out$'
_ST_RUN --abort
git config --global --unset edit.verifyBudget
unfunction _FH_SPAN _FH_WALKED
cd "$TMP/repo"
