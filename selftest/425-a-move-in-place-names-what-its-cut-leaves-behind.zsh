# `--move … --at=<cut>` of commits already right after the cut's commit names what moving the tag
# alone leaves, as one moving commits does – both lines went missing:
# • The push that moves it on each remote a fetch maps the tag under, the branch still unmoved
# • The local branches still holding its old commit, which it no longer marks there
# • A cut no remote holds, its old commit on no other branch, names neither
_ST_SCENARIO "\e[1;96m[425] a move in place names what its cut leaves behind\e[0m"
local PC_TIP PC_PUSH='^Tag cut-1 is pushed and stays there as it was – moving it there too is yours to do: git push --force origin refs/tags/cut-1$'
local PC_HOLD='^Tag cut-1 no longer marks its old commit on the branches still holding it: side$'
_ST_PZ_NEW pc-in
git config edit.followTag 'cut-*'
_ST_PZ_C a.txt a "PC A" && git tag cut-1 && git branch side && _ST_PZ_C b.txt b "PC B" && _ST_PZ_C c.txt c "PC C"
git remote add origin "$TMP/pc-nowhere.git" && git update-ref refs/remotes/origin/tags/cut-1 cut-1
PC_TIP=$(git rev-parse HEAD)
_ST_RUN --move="$(git rev-parse HEAD~1)" --at=cut-1
_ST_EQ "the commit in place joins the pushed cut, the branch unmoved" "${RC}:$(git rev-parse HEAD):$(git rev-parse cut-1)" "0:${PC_TIP}:$(git rev-parse HEAD~1)"
_ST_OUT_HAS "saying the tag took it in" "^Tag cut-1 took in what already sat right after its commit"
_ST_OUT_HAS "naming the push that moves it on the remote" "$PC_PUSH"
_ST_OUT_HAS "naming the branch still holding its old commit" "$PC_HOLD"
_ST_OUT_HAS "under the trailer naming the tag's move" "^git-edit: ok – refs/heads/main unchanged, cut-1 moved onto "
# As a move that rewrites names them, for parity
_ST_RUN --undo
_ST_RUN --move="$(git rev-parse HEAD)" --at=cut-1
_ST_EQ "a move rewriting the line lands" "${RC}:$(git log --format=%s | tr '\n' '|')" "0:PC B|PC C|PC A|"
_ST_OUT_HAS "naming the same push" "$PC_PUSH"
_ST_OUT_HAS "and the same branch" "$PC_HOLD"
# No remote holding it and no other branch, nothing to name
_ST_PZ_NEW pc-local
git config edit.followTag 'cut-*'
_ST_PZ_C a.txt a "PC A" && git tag cut-1 && _ST_PZ_C b.txt b "PC B" && _ST_PZ_C c.txt c "PC C"
git remote add origin "$TMP/pc-nowhere.git"
_ST_RUN --move="$(git rev-parse HEAD~1)" --at=cut-1
_ST_EQ "an unpushed cut takes the commit in place" "${RC}:$(git rev-parse cut-1)" "0:$(git rev-parse HEAD~1)"
_ST_OUT_HAS "saying so" "^Tag cut-1 took in what already sat right after its commit"
_ST_OUT_LACKS "naming no push" "is pushed and stays there"
_ST_OUT_LACKS "nor any branch" "no longer marks its old commit"
cd "$TMP/repo"
