# `--exec` refuses a result taking a commit a remote-tracking ref holds off the branch, as every
# other mode refuses that commit, wherever the ref's tip stands:
# • Past the old tip, a collaborator's commit fetched but not pulled – a dry run refused alike
# • On a branch of its own, forked from a commit mid-span the command rewrites
# • Rewriting only what no ref holds still lands, as does `--allow-pushed`
_ST_SCENARIO "\e[1;96m[356] an exec takes no commit a remote ref holds off the branch\e[0m"
local XP_A XP_B XP_C XP_TIP

# A ref past the tip – a fetched commit on top of the one the command amends
_ST_PZ_NEW xp-ahead
_ST_PZ_C a.txt a "XP A"
_ST_PZ_C b.txt b "XP B"
XP_B=$(git rev-parse HEAD)
git update-ref refs/remotes/origin/main "$(git commit-tree -p HEAD -m "XP fetched" "HEAD^{tree}")"
_ST_RUN --exec -- git commit -q --amend -m "XP B amended"
_ST_EQ "amending a commit a ref past the tip holds refuses, the branch unmoved" "$RC:$(git rev-parse HEAD)" "1:$XP_B"
_ST_OUT_HAS "naming that commit and the ref" "takes ${XP_B:0:7} off main (on: origin/main)"
_ST_RUN --exec --dry-run -- git commit -q --amend -m "XP B amended"
_ST_EQ "a dry run refuses it too" "$RC:$(git rev-parse HEAD)" "1:$XP_B"
_ST_OUT_HAS "as pushed history" 'rewrote pushed history'
_ST_RUN --exec -- git commit -q --allow-empty -m "XP on top"
_ST_EQ "a commit added on top lands" "$RC:$(git log -1 --format=%s)" "0:XP on top"
_ST_RUN --exec -- git commit -q --amend --allow-empty -m "XP on top amended"
_ST_EQ "and an amend of what no ref holds lands" "$RC:$(git log -1 --format=%s)" "0:XP on top amended"
git reset -q --hard "$XP_B"
_ST_RUN --exec --allow-pushed -- git commit -q --amend -m "XP B amended"
_ST_EQ "--allow-pushed lands the pushed one" "$RC:$(git log -1 --format=%s)" "0:XP B amended"

# A ref on a branch of its own, forked from B – the tip above it unpushed
_ST_PZ_NEW xp-fork
_ST_PZ_C a.txt a "XP-A"
XP_A=$(git rev-parse HEAD)
_ST_PZ_C b.txt b "XP-B"
XP_B=$(git rev-parse HEAD)
_ST_PZ_C c.txt c "XP-C"
XP_TIP=$(git rev-parse HEAD)
git update-ref refs/remotes/origin/topic "$(git commit-tree -p "$XP_B" -m "XP topic" "$XP_B^{tree}")"
git update-ref refs/remotes/origin/base "$XP_A"
_ST_RUN --exec -- env 'GIT_SEQUENCE_EDITOR=sed -i.bak 1s/^pick/reword/' 'GIT_EDITOR=sed -i.bak 1s/^XP-B$/XP-BB/' git rebase -qi HEAD~2
_ST_EQ "rewording a commit a forked ref holds refuses, the branch unmoved" "$RC:$(git rev-parse HEAD)" "1:$XP_TIP"
_ST_OUT_HAS "naming that commit and the ref" "takes ${XP_B:0:7} off main (on: origin/topic)"
git reset -q --hard "$XP_TIP"
_ST_RUN --exec -- env 'GIT_SEQUENCE_EDITOR=sed -i.bak 1s/^pick/reword/' 'GIT_EDITOR=sed -i.bak 1s/^XP-C$/XP-CC/' git rebase -qi HEAD~1
_ST_EQ "rewording the unpushed tip above it lands" "$RC:$(git log -1 --format=%s):$(git rev-parse HEAD~1)" "0:XP-CC:$XP_B"
XP_C=$(git rev-parse HEAD)
_ST_RUN --exec -- git reset -q --hard "$XP_A"
_ST_EQ "a reset dropping the forked ref's commit refuses" "$RC:$(git rev-parse HEAD)" "1:$XP_C"
_ST_OUT_HAS "naming it" "takes ${XP_B:0:7} off main (on: origin/topic)"
cd "$TMP/repo"
