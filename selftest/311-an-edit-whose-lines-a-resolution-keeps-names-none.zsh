# Lines an in-place edit removed that a later commit's replay holds again only through the
# caller's resolution of its stop are that resolution's doing – the trailer names none
_ST_SCENARIO "\e[1;96m[311] an edit whose lines a resolution keeps names none\e[0m"
local RK_T RK_WT
_ST_PZ_NEW rk
print -l x y z > f.txt && git add f.txt && git commit -qm "RK target"
RK_T=$(git rev-parse HEAD)
print -l x1 y z > f.txt && git commit -qam "RK rewrites x"
print g > g.txt && git add g.txt && git commit -qm "RK other"
_ST_RUN "$RK_T"
RK_WT=$(_ST_PZ_WT)
print -l y z > "${RK_WT:-$ST_NO_WT}/f.txt" && git -C "${RK_WT:-$ST_NO_WT}" add f.txt
_ST_RUN --continue
_ST_EQ "the replay of the commit rewriting the removed line stops" "$RC" "2"
# Resolved keeping the line the edit removed
_ST_RESOLVE "${RK_WT:-$ST_NO_WT}" f.txt "$(print -l x y z)"
_ST_RUN --continue
_ST_EQ "resolved so, it lands" "$RC:$(git show HEAD:f.txt | tr '\n' ' ')" "0:x y z "
_ST_OUT_LACKS "naming nothing put back" 'put back by'
cd "$TMP/repo"
