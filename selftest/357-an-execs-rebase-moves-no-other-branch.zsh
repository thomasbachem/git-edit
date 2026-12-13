# An `--exec` command's rebase moves no branch but the one the run lands, whatever
# `rebase.updateRefs` says – git would move one in the span before any gate or the CAS:
# • A dry run, a failed verify and a pushed refusal each leave a side branch where it was
# • A landed run leaves it too, naming it as every rewrite does
# • An explicit `--update-refs` is the command's own and still moves it
_ST_SCENARIO "\e[1;96m[357] an exec's rebase moves no other branch\e[0m"
local XU_SIDE XU_TIP
local -a XU_REWORD=(env 'GIT_SEQUENCE_EDITOR=sed -i.bak 1s/^pick/reword/' 'GIT_EDITOR=sed -i.bak 1s/^XU-D$/XU-DD/' git rebase -qi HEAD~2)
_ST_PZ_NEW xu
for XU_TIP in A B C D E; do _ST_PZ_C "$XU_TIP.txt" "$XU_TIP" "XU-$XU_TIP"; done
git branch side HEAD~1
git config rebase.updateRefs true
XU_SIDE=$(git rev-parse side) XU_TIP=$(git rev-parse HEAD)
# Each run starts with side on D, so a miss shows in its own check alone
_ST_RUN --exec --dry-run -- "${XU_REWORD[@]}"
_ST_EQ "a dry run's rebase builds, the branch unmoved" "$RC:$(git rev-parse HEAD)" "0:$XU_TIP"
_ST_OUT_HAS "as a dry run" 'Dry run – built'
_ST_EQ "and moves no side branch in the span" "$(git rev-parse side)" "$XU_SIDE"
git branch -f side "$XU_SIDE"
_ST_RUN --exec --verify=false -- "${XU_REWORD[@]}"
_ST_EQ "a run its verify refuses lands nothing" "$RC:$(git rev-parse HEAD)" "1:$XU_TIP"
_ST_EQ "and moves no side branch" "$(git rev-parse side)" "$XU_SIDE"
git branch -f side "$XU_SIDE"
git update-ref refs/remotes/origin/main "$XU_TIP"
_ST_RUN --exec -- "${XU_REWORD[@]}"
_ST_EQ "a run the pushed guard refuses lands nothing" "$RC:$(git rev-parse HEAD)" "1:$XU_TIP"
_ST_EQ "and moves no side branch" "$(git rev-parse side)" "$XU_SIDE"
git branch -f side "$XU_SIDE"
git update-ref -d refs/remotes/origin/main
_ST_RUN --exec -- "${XU_REWORD[@]}"
_ST_EQ "a run that lands rewords D" "$RC:$(git log -1 --format=%s HEAD~1)" "0:XU-DD"
_ST_EQ "leaving the side branch where it was" "$(git rev-parse side)" "$XU_SIDE"
_ST_OUT_HAS "naming it" '^Branch side points into the rewritten span'
_ST_OUT_HAS "and why the key moved nothing" 'rebase.updateRefs is set, but git edit moves only the branch it rewrites'
# `--update-refs` came with git 2.38
if [[ "$(LC_ALL=C command git rebase -h 2>&1)" == *update-refs* ]]; then
	git reset -q --hard "$XU_TIP"
	git branch -f side "$XU_SIDE"
	_ST_RUN --exec -- env 'GIT_SEQUENCE_EDITOR=sed -i.bak 1s/^pick/reword/' 'GIT_EDITOR=sed -i.bak 1s/^XU-D$/XU-DD/' git rebase -qi --update-refs HEAD~2
	_ST_EQ "an explicit --update-refs lands" "$RC:$(git log -1 --format=%s HEAD~1)" "0:XU-DD"
	_ST_EQ "moving the side branch as the command asked" "$(git rev-parse side)" "$(git rev-parse HEAD~1)"
fi
cd "$TMP/repo"
