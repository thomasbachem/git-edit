# An edit's `--status` reads commits made at its stop as its resume does
# – what the replay builds on, nothing built yet, changes beside them named as what
# `--continue` refuses – never as a result past the amend whose edits land nowhere
_ST_SCENARIO "\e[1;96m[352] an edit's status names commits made at its stop\e[0m"
local CS_WT

_ST_PZ_NEW cs
_ST_PZ_C a.txt a "CS A" && _ST_PZ_C b.txt b "CS B" && _ST_PZ_C c.txt c "CS C"
_ST_RUN HEAD~1
CS_WT=$(_ST_PZ_WT)
print -r -- b2 > "${CS_WT:-$ST_NO_WT}/b.txt" && git -C "${CS_WT:-$ST_NO_WT}" commit -q -a --amend -m "CS B by hand"
_ST_RUN --status
_ST_OUT_HAS "an amend made by hand at the stop reads as what the replay builds on" 'Commits were made at the stop, up to [0-9a-f]\{7\} – git edit --continue replays what followed the paused commit onto them'
_ST_OUT_LACKS "never as a built result whose edits land nowhere" 'land nowhere'
_ST_OUT_LACKS "nothing uncommitted beside it named" 'still uncommitted'
print -r -- b3 > "${CS_WT:-$ST_NO_WT}/b.txt"
_ST_RUN --status
_ST_OUT_HAS "a change beside it named as refused" 'Changes beside them are still uncommitted'
git -C "${CS_WT:-$ST_NO_WT}" checkout -q -- b.txt
_ST_RUN --continue
_ST_EQ "and its resume lands it, what followed replayed onto it" "$RC:$(git log --format=%s | tr '\n' '|')" "0:CS C|CS B by hand|CS A|"
cd "$TMP/repo"
