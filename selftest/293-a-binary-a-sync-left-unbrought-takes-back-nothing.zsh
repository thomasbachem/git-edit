# A binary a landing's sync left unbrought takes back nothing – committed whole
# it refuses, naming the path and a remedy no merge stands in for, until it
# holds what landed, as its edits made again on the tip's copy do with `--base`
_ST_SCENARIO "\e[1;96m[293] a binary a sync left unbrought takes back nothing\e[0m"
local UB_T
_ST_PZ_NEW ub1
printf 'BIN\0base-%04d\n' {1..50} > img.bin && git add img.bin && git commit -qm "UB base"
printf 'BIN\0base-%04d\n' {1..50} | sed 's/base-0003/mine-0003/' > img.bin
printf 'BIN\0base-%04d\n' {1..50} | sed 's/base-0040/peer-0040/' > "$TMP/ub-peer.bin"
GIT_EDIT_ACTOR=ub-peer _ST_RUN --commit --text "UB peer" --put "img.bin=$TMP/ub-peer.bin"
UB_T=$(git rev-parse HEAD)
_ST_EQ "the landing's sync leaves the binary as it was, recorded" \
	"$(grep -ac mine-0003 img.bin):$(cut -f2 .git/git-edit-unbrought 2>/dev/null)" "1:img.bin"
export GIT_EDIT_ACTOR=ub-self
_ST_RUN --commit --text "UB whole" -- img.bin
_ST_EQ "the binary committed whole refuses" "$RC:$(git rev-parse HEAD)" "1:$UB_T"
_ST_OUT_HAS "naming it" "img\.bin – ub-peer's commit run .*, its sync leaving the binary in your checkout as it was"
_ST_OUT_HAS "and its remedy" "Your img\.bin predates what landed, a binary its sync left as it was, which no merge reads – make your edits again on the tip's copy"
git show HEAD:img.bin | sed 's/base-0003/mine-0003/' > img.bin
_ST_RUN --commit --text "UB redone" --base="$UB_T" -- img.bin
_ST_EQ "its edits made again on the tip's copy land with --base, keeping what landed" \
	"$RC:$(git show HEAD:img.bin | grep -ac -e mine-0003 -e peer-0040)" "0:2"
export GIT_EDIT_ACTOR=
cd "$TMP/repo"
