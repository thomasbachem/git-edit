# A resume's pushed check reads every commit its landing takes off the branch, not only the oldest
# by date – around a merge the set has several oldest, and the one pushed while it paused refuses
_ST_SCENARIO "\e[1;96m[394] a resume guards every commit it takes off, a merge's side too\e[0m"
local PL_I PL_PRE PL_WT
for PL_I in 1 2; do
	# F1 made before S1, so a walk by date lists the unpushed F1 first
	_ST_PZ_NEW pl$PL_I
	git init -q --bare "$TMP/pl$PL_I.git" && git remote add origin "$TMP/pl$PL_I.git"
	_ST_PZ_C base.txt base "PL base" && git push -q origin main
	git switch -q -c feat && _ST_PZ_C f.txt f "PL F1"
	git switch -q -c side main && _ST_PZ_C s.txt s "PL S1"
	git switch -q feat && git merge -q --no-ff side -m "PL M" && _ST_PZ_C c.txt feat "PL F2"
	git switch -q main && _ST_PZ_C c.txt main "PL M1" && git push -q origin main
	git switch -q feat
	PL_PRE=$(git rev-parse HEAD)
	# Replanting F2 alone drops F1, S1 and the merge, pausing on F2's conflict
	_ST_RUN --onto=main --base="$(git rev-parse HEAD~1)"
	_ST_EQ "the replant pauses" "$RC" "2"
	PL_WT=$(_ST_PZ_WT)
	print -r -- feat > "${PL_WT:-$ST_NO_WT}/c.txt" && git -C "${PL_WT:-$ST_NO_WT}" add c.txt
	if [ $PL_I = 1 ]; then
		git push -q origin side
		_ST_RUN --continue
		_ST_EQ "a resume taking off a merge's side pushed while it paused refuses" "$RC:$(git rev-parse HEAD)" "1:$PL_PRE"
		_ST_OUT_HAS "naming that commit" "Landing it takes $(git rev-parse --short=7 side) off feat, pushed while this paused (on: origin/side)"
		_ST_RUN --continue --allow-pushed
		_ST_EQ "and lands once allowed" "$RC:$(git log --format=%s | tr '\n' '|')" "0:PL F2|PL M1|PL base|"
	else
		_ST_RUN --continue
		_ST_EQ "with nothing pushed it lands" "$RC:$(git log --format=%s | tr '\n' '|')" "0:PL F2|PL M1|PL base|"
	fi
done
cd "$TMP/repo"
