# A reorder guards the oldest commit it rebuilds, not the oldest it names – those named first that
# keep their places keep their SHAs, so a pushed one among them refuses nothing:
# • Named ahead of the commits that trade places, the last pushed commit stays as it was
# • One whose place changes is guarded, though named after an unchanged one
_ST_SCENARIO "\e[1;96m[393] a reorder guards the oldest commit it moves, not the oldest it names\e[0m"
local RG_A RG_B RG_C RG_D RG_E RG_T
_ST_PZ_NEW rg
git init -q --bare "$TMP/rg.git" && git remote add origin "$TMP/rg.git"
# A root below them all, as a replay from `--root` may rebuild one in place
_ST_PZ_C o.txt o "RG O" && _ST_PZ_C a.txt a "RG A" && _ST_PZ_C b.txt b "RG B" && git push -q origin main
_ST_PZ_C c.txt c "RG C" && _ST_PZ_C d.txt d "RG D" && _ST_PZ_C e.txt e "RG E"
RG_A=$(git rev-parse HEAD~4) RG_B=$(git rev-parse HEAD~3) RG_C=$(git rev-parse HEAD~2) RG_D=$(git rev-parse HEAD~1) RG_E=$(git rev-parse HEAD)

# The pushed B named first, only D and E trading places
_ST_RUN --reorder "$RG_B" "$RG_C" "$RG_E" "$RG_D"
_ST_EQ "a reorder keeping the pushed commit in place lands" "$RC:$(git log --format=%s | tr '\n' '|')" "0:RG D|RG E|RG C|RG B|RG A|RG O|"
_ST_EQ "B and C keep their SHAs" "$(git rev-parse HEAD~2 HEAD~3 | tr '\n' ' ')" "$RG_C $RG_B "
_ST_OUT_LACKS "nothing said pushed" 'already pushed'

# Both pushed commits named, A and B in place, C and the rest trading places
RG_D=$(git rev-parse HEAD) RG_E=$(git rev-parse HEAD~1)
_ST_RUN --reorder "$RG_A" "$RG_B" "$RG_D" "$RG_C" "$RG_E"
_ST_EQ "every pushed commit ahead of the change kept, it lands" "$RC:$(git log --format=%s | tr '\n' '|')" "0:RG E|RG C|RG D|RG B|RG A|RG O|"
_ST_EQ "A and B keep their SHAs" "$(git rev-parse HEAD~3 HEAD~4 | tr '\n' ' ')" "$RG_B $RG_A "

# The pushed B itself moving refuses, the commit named first or not
RG_T=$(git rev-parse HEAD) RG_D=$(git rev-parse HEAD~2) RG_C=$(git rev-parse HEAD~1)
_ST_RUN --reorder "$RG_D" "$RG_B" "$RG_C" "$RG_T"
_ST_EQ "a reorder moving the pushed commit refuses" "$RC:$(git rev-parse HEAD)" "1:$RG_T"
_ST_OUT_HAS "naming it" "Commit ${RG_B:0:7} is already pushed"
_ST_RUN --reorder "$RG_A" "$RG_C" "$RG_B" "$RG_D" "$RG_T"
_ST_EQ "and one whose first change is the pushed commit refuses, an unchanged one named ahead" "$RC:$(git rev-parse HEAD)" "1:$RG_T"
_ST_OUT_HAS "naming that commit, not the one ahead" "Commit ${RG_B:0:7} is already pushed"

# Pushed up to C, the first commit to change, after two kept in place – refused
git push -q origin "${RG_C}:refs/heads/main"
_ST_RUN --reorder "$RG_B" "$RG_D" "$RG_T" "$RG_C"
_ST_EQ "a reorder whose first change is pushed refuses" "$RC:$(git rev-parse HEAD)" "1:$RG_T"
_ST_OUT_HAS "naming it" "Commit ${RG_C:0:7} is already pushed"
cd "$TMP/repo"
