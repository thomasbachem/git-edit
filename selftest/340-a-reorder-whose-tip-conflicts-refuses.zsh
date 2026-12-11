# A move or reorder whose commits end on another tree conflicts at the pre-op tip when it edits
# the same file – refused as a clean replay is, never auto-resolved into the tip's own change
_ST_SCENARIO "\e[1;96m[340] a reorder whose tip conflicts refuses\e[0m"
local OT_T OT_D
for OT_MODE in move reorder; do
	_ST_PZ_NEW "ot-$OT_MODE"
	_ST_PZ_C f $'1\n2\n3' "OT A"
	_ST_PZ_C f $'1\n2\nx\n3' "OT B"
	_ST_PZ_C f $'1c\n2\n3' "OT C"
	_ST_PZ_C f $'1c\n2\n3y' "OT D"
	OT_T=$(git rev-parse HEAD) OT_D=$(git show --format= HEAD -- f | grep -E '^[-+][^-+]')
	if [ $OT_MODE = move ]; then
		_ST_RUN --move=":/^OT C" --before=":/^OT B"
	else
		_ST_RUN --reorder "$(git rev-parse ':/^OT C')" "$(git rev-parse ':/^OT B')"
	fi
	_ST_EQ "a $OT_MODE ending elsewhere refuses at its tip's conflict, nothing landed" "$RC:$(git rev-parse HEAD)" "1:$OT_T"
	_ST_OUT_HAS "naming the path it changes" "no longer ends on the tree it began with: moving the commits changes the content of f,"
	_ST_OUT_LACKS "never auto-resolving the tip" 'auto-resolved'
	_ST_EQ "the tip keeping its own change" "$(git show --format= HEAD -- f | grep -E '^[-+][^-+]')" "$OT_D"
	_ST_CHECK "leaving no pause behind" test ! -f "$(git rev-parse --git-common-dir)/git-edit-state"
	_ST_EQ "nor its worktree" "$(git worktree list | wc -l | tr -d ' ')" "1"
done
unset OT_MODE
# A resume whose earlier stop left out lines of its commit pauses at the final step, never moving
# them into the commit there – on the pre-op tip, on a commit moved above it, and where the lines
# only change places – and names them, where advising the pre-op content landed them all the same
local OT_WT OT_ORDER OT_TAKES
for OT_ORDER in tip below moved; do
	_ST_PZ_NEW "ot-resume-$OT_ORDER"
	_ST_PZ_C f $'1\n2\n3\n4\n5\n6\n7\n8\n9' "OT base"
	_ST_PZ_C f $'1\nA\n3\n4\n5\n6\n7\n8\n9' "OT A"
	_ST_PZ_C f $'1\nA\nB\n4\n5\n6\n7\nB8\n9' "OT B"
	_ST_PZ_C f $'1\nA\nB\n4\n5\n6\n7\nB8\nC' "OT C"
	[ $OT_ORDER = moved ] && {
		git reset -q --hard HEAD~3
		_ST_PZ_C f $'1\nA\n3\n4\n5\n6\n8\n7\n9' "OT A"
		_ST_PZ_C f $'1\nA\n3\n4\n5\n6\n8\n7\nC' "OT B"
		_ST_PZ_C f $'1\nA\n3\n4\n5\nX\n8\n7\nC' "OT C"
	}
	OT_T=$(git rev-parse HEAD)
	if [ $OT_ORDER = tip ]; then
		# B A C – B's stop resolved without its line 8, A's as it was
		_ST_RUN --reorder HEAD~1 HEAD~2 HEAD
		OT_WT=$(_ST_PZ_WT)
		print -l 1 2 B 4 5 6 7 8 9 > "${OT_WT:-$ST_NO_WT}/f" && git -C "${OT_WT:-$ST_NO_WT}" add f
		_ST_RUN --continue
		print -l 1 A B 4 5 6 7 8 9 > "${OT_WT:-$ST_NO_WT}/f" && git -C "${OT_WT:-$ST_NO_WT}" add f
		OT_TAKES='^  +B8$'
	elif [ $OT_ORDER = moved ]; then
		# C A B – A's stop resolved without its swap of 7 and 8
		_ST_RUN --reorder HEAD HEAD~2 HEAD~1
		OT_WT=$(_ST_PZ_WT)
		print -l 1 2 3 4 5 X 7 8 9 > "${OT_WT:-$ST_NO_WT}/f" && git -C "${OT_WT:-$ST_NO_WT}" add f
		_ST_RUN --continue
		print -l 1 A 3 4 5 X 7 8 9 > "${OT_WT:-$ST_NO_WT}/f" && git -C "${OT_WT:-$ST_NO_WT}" add f
		OT_TAKES='^  +[78]$'
	else
		# A C B – C's stop resolved with a line of no commit's, B then the final step
		_ST_RUN --reorder HEAD~2 HEAD HEAD~1
		OT_WT=$(_ST_PZ_WT)
		print -l 1 A 3 4 5 6 X 8 C > "${OT_WT:-$ST_NO_WT}/f" && git -C "${OT_WT:-$ST_NO_WT}" add f
		OT_TAKES='^  -X$'
	fi
	_ST_RUN --continue
	_ST_EQ "a resume conflicting at its final step after a stop lost lines pauses ($OT_ORDER)" "$RC:$(git rev-parse HEAD)" "2:$OT_T"
	_ST_OUT_LACKS "never auto-resolving them into its commit ($OT_ORDER)" 'auto-resolved'
	_ST_OUT_HAS "naming them ($OT_ORDER)" "$OT_TAKES"
	_ST_OUT_LACKS "never the pre-op content as the resolution ($OT_ORDER)" 'resolution is exactly the pre-op content'
	_ST_RUN --abort
done
# Two commits changing one line swap as before, that line no lost one
_ST_PZ_NEW ot-same-line
_ST_PZ_C f 'k = [a, b]' "OT base"
_ST_PZ_C f 'k = [z, a, b]' "OT A"
_ST_PZ_C f 'k = [z, a, b, mine]' "OT B"
OT_T=$(git rev-parse 'HEAD^{tree}')
_ST_RUN --reorder HEAD HEAD~1
OT_WT=$(_ST_PZ_WT)
print -r -- 'k = [a, b, mine]' > "${OT_WT:-$ST_NO_WT}/f" && git -C "${OT_WT:-$ST_NO_WT}" add f
_ST_RUN --continue
_ST_EQ "two commits changing one line swap, the final step resolving itself" "$RC:$(git rev-parse 'HEAD^{tree}'):$(git log --format=%s -2 | tr '\n' ' ')" "0:$OT_T:OT A OT B "
_ST_OUT_HAS "as it says" 'Final step auto-resolved'
cd "$TMP/repo"
