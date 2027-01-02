# A history built on an earlier tip lands on none its builder never saw, `--base` or not:
# • `--base` naming a tip looked up as the run started refuses, naming what it lacks and the way on
# • One the command went to, or had a rebase replay, making it anew is a history built elsewhere too
# • It counts from its first commit, as what landed while it was being built is missing as well
# • Nothing missing lands: carried over by hand, a rebuild keeping its dates, a tip the branch had
_ST_SCENARIO "\e[1;96m[449] an exec base the history was never built on refuses\e[0m"
local BA_WAS BA_BUILT BA_TIP BA_NEW BA_LOG BA_CARRY BA_ANEW BA_KEEP=$TMP/ba-keep.sh
# Rebuilds main's last two commits beside it, the older one changed, as a script would elsewhere
_BA_BUILD () {
	# Args: [<commit landing on main between the two>]
	git checkout -q --detach HEAD~2 && _ST_PZ_C c.txt "c built" "BA c"
	[ -n "$1" ] && git switch -q main && _ST_PZ_C "$1.txt" peer "BA $1" && git checkout -q --detach HEAD@{2}
	git cherry-pick "$BA_WAS" >/dev/null 2>&1
	BA_BUILT=$(git rev-parse HEAD)
	git switch -q main
}
_BA_LOG () { git log --format=%s | tr '\n' '|'; }
_ST_PZ_NEW ba
_ST_PZ_C a.txt a "BA a" && _ST_PZ_C b.txt b "BA b" && _ST_PZ_C c.txt c "BA c" && _ST_PZ_C d.txt d "BA d"
BA_WAS=$(git rev-parse HEAD)
_BA_BUILD
_ST_PZ_C p.txt peer "BA peer"
BA_TIP=$(git rev-parse HEAD)
_ST_RUN --exec --base="$BA_TIP" -- git reset -q --hard "$BA_BUILT"
_ST_EQ "a history built before the tip --base names refuses" "$RC:$(git rev-parse HEAD)" "1:$BA_TIP"
_ST_OUT_HAS "saying what it was built on" "^${BA_BUILT:0:7} was begun with main at ${BA_WAS:0:7}, so never built on --base ${BA_TIP:0:7}"
_ST_OUT_HAS "naming what it lacks" '^    [0-9a-f]\{7,\} BA peer$'
_ST_OUT_HAS "and that alone" 'lacks the change of 1 commit(s)'
BA_CARRY=$(sed -n 's/.*Carry them onto what it built: git edit //p' <<<"$OUT")
# A reset to it, then every commit made anew: the result holds none made before the run
BA_ANEW="git reset -q --hard $BA_BUILT && git rebase -q --force-rebase HEAD~2"
_ST_RUN --exec --base="$BA_TIP" -- sh -c "$BA_ANEW"
_ST_EQ "nor does one made anew from it" "$RC:$(git rev-parse HEAD)" "1:$BA_TIP"
_ST_RUN --exec -- sh -c "$BA_ANEW"
_ST_EQ "nor that without --base" "$RC:$(git rev-parse HEAD)" "1:$BA_TIP"
_ST_OUT_HAS "told from the history it went to" "^The result was built on ${BA_BUILT:0:7}, a history of 2 commit(s) made before this run"
_ST_OUT_HAS "with the tip that one most likely rests on" "most likely ${BA_WAS:0:12}, where main stood as it was begun"
_ST_RUN --exec -- git rebase -q --force-rebase --onto "$BA_WAS~2" "$BA_WAS~2" "$BA_BUILT"
_ST_EQ "nor one a rebase names as its branch" "$RC:$(git rev-parse HEAD)" "1:$BA_TIP"
_ST_OUT_HAS "told by that too" "^The result was built on ${BA_BUILT:0:7}, "
_ST_RUN --exec --dry-run --base="$BA_TIP" -- git reset -q --hard "$BA_BUILT"
_ST_EQ "a dry run says so too" "$RC" "1"
_ST_RUN ${(z)BA_CARRY}
_ST_EQ "the printed carry lands both" "$RC:$(_BA_LOG):$(git show HEAD:c.txt)" "0:BA peer|BA d|BA c|BA b|BA a|:c built"

# While a rebase naming the tip itself as its branch drops what it was told to
_ST_RUN --exec -- git rebase -q --onto HEAD~4 HEAD~3 "$(git rev-parse HEAD)"
_ST_EQ "a rebase naming the tip lands" "$RC:$(_BA_LOG)" "0:BA peer|BA d|BA c|BA a|"

# What landed while it was being built counts, in the carry too, where its newest commit is younger
git reset -q --hard "$BA_WAS"
_BA_BUILD meanwhile
_ST_PZ_C p.txt peer "BA peer"
BA_TIP=$(git rev-parse HEAD)
_ST_RUN --exec --base="$BA_TIP" -- git reset -q --hard "$BA_BUILT"
_ST_EQ "one lacking what landed as it was built refuses" "$RC:$(git rev-parse HEAD)" "1:$BA_TIP"
_ST_OUT_HAS "naming that as well" '^    [0-9a-f]\{7,\} BA meanwhile$'
_ST_RUN ${(z)$(sed -n 's/.*Carry them onto what it built: git edit //p' <<<"$OUT")}
_ST_EQ "its carry taking both along" "$RC:$(_BA_LOG):$(git show HEAD:c.txt)" "0:BA peer|BA meanwhile|BA d|BA c|BA b|BA a|:c built"
git reset -q --hard "$BA_WAS"
_BA_BUILD meanwhile
BA_TIP=$(git rev-parse HEAD)
_ST_RUN --exec --base="$BA_TIP" -- git reset -q --hard "$BA_BUILT"
_ST_EQ "as does one lacking that alone" "$RC:$(git rev-parse HEAD)" "1:$BA_TIP"

# A peer's fold takes no commit off, and its lines would go as quietly
git reset -q --hard "$BA_WAS"
_BA_BUILD
git checkout -q --detach HEAD~1 && print -r -- folded > e.txt && git add e.txt && git commit -q --amend --no-edit && git cherry-pick main >/dev/null 2>&1
BA_TIP=$(git rev-parse HEAD)
git switch -q main && git reset -q --hard "$BA_TIP"
_ST_RUN --exec --base="$BA_TIP" -- git reset -q --hard "$BA_BUILT"
_ST_EQ "one lacking a peer's fold refuses" "$RC:$(git rev-parse HEAD)" "1:$BA_TIP"
_ST_OUT_HAS "naming the commit folded into" '^    [0-9a-f]\{7,\} BA c$'
_ST_OUT_LACKS "not the one replayed above it" '^    [0-9a-f]\{7,\} BA d$'
_ST_OUT_HAS "and where to build it again" "Build it again on the tip .*, never go to ${BA_BUILT:0:7}"

# What lacks nothing lands as ever
git reset -q --hard "$BA_WAS"
_BA_BUILD
_ST_PZ_C p.txt peer "BA peer"
BA_TIP=$(git rev-parse HEAD)
_ST_RUN --exec --base="$BA_TIP" -- sh -c "git reset -q --hard $BA_BUILT && git cherry-pick $BA_TIP"
_ST_EQ "one taking the peer's commit along by hand lands" "$RC:$(_BA_LOG):$(git show HEAD:c.txt)" "0:BA peer|BA d|BA c|BA b|BA a|:c built"
if _ST_MERGE_BASE_OK; then
	git reset -q --hard "$BA_TIP"
	_ST_RUN --exec --base="$BA_TIP" -- sh -c "git reset -q --hard $BA_BUILT && git cherry-pick -n $BA_TIP && git commit -q --amend --no-edit"
	_ST_EQ "and one squashing it into another" "$RC:$(_BA_LOG):$(git show HEAD:p.txt)" "0:BA d|BA c|BA b|BA a|:peer"
fi
_ST_RUN --exec --base="$(git rev-parse HEAD)" -- git reset -q --hard "$BA_TIP"
_ST_EQ "as does going back to a tip the branch had" "$RC:$(git rev-parse HEAD)" "0:$BA_TIP"

# Past this caller's own moves alone, as one landed again after an undo takes back a peer's since
git reset -q --hard "$BA_WAS"
_BA_BUILD
_ST_RUN --exec --base="$BA_WAS" -- git reset -q --hard "$BA_BUILT"
_ST_RUN --undo
print -r -- peer > p.txt && git add p.txt && GIT_EDIT_ACTOR=peer _ST_RUN --commit --text "BA peer" -- p.txt
BA_TIP=$(git rev-parse HEAD)
_ST_RUN --exec --base="$BA_TIP" -- git reset -q --hard "$BA_BUILT"
_ST_EQ "but not past a peer's landing" "$RC:$(git rev-parse HEAD)" "1:$BA_TIP"

# A rebuild that keeps its commits' dates, one of them reworded too,
# reads as older than the landing of the tip it rests on
git reset -q --hard "$BA_WAS"
git checkout -q --detach && _ST_PZ_C p.txt peer "BA peer" && BA_TIP=$(git rev-parse HEAD)
git switch -q main && git reset -q --hard "$BA_TIP"
cat > "$BA_KEEP" <<'SH'
P=$(git rev-parse HEAD~3)
for C in $(git rev-list --reverse HEAD~3..HEAD); do
	git read-tree "$C" && git update-index --add --cacheinfo "100644,$(echo swept | git hash-object -w --stdin),p.txt"
	P=$(GIT_AUTHOR_DATE=$(git log -1 --format=%ad --date=raw "$C") GIT_COMMITTER_DATE=$(git log -1 --format=%cd --date=raw "$C") \
		git commit-tree "$(git write-tree)" -p "$P" -m "$(git log -1 --format=%s "$C" | sed "s/BA d/BA D/")")
done
git reset -q --hard "$P"
SH
_ST_RUN --exec --base="$BA_TIP" -- sh "$BA_KEEP"
_ST_EQ "a rebuild keeping its dates lands" "$RC:$(_BA_LOG):$(git show HEAD:p.txt)" "0:BA peer|BA D|BA c|BA b|BA a|:swept"

# One commit dated as the one it replaces by chance is no rebuild keeping its dates
git reset -q --hard "$BA_WAS"
git checkout -q --detach HEAD~2 && _ST_PZ_C c.txt "c built" "BA c"
GIT_COMMITTER_DATE=$(git log -1 --format=%cd --date=raw "$BA_WAS") git cherry-pick "$BA_WAS" >/dev/null 2>&1
BA_BUILT=$(git rev-parse HEAD)
git switch -q main && _ST_PZ_C p.txt peer "BA peer"
BA_TIP=$(git rev-parse HEAD)
_ST_RUN --exec --base="$BA_TIP" -- git reset -q --hard "$BA_BUILT"
_ST_EQ "a date shared by one commit alone excuses nothing" "$RC:$(git rev-parse HEAD)" "1:$BA_TIP"

# Built on a landing of this caller's own while that was still being checked – a peer's, nobody saw
local BA_HOW BA_WANT
for BA_HOW BA_WANT in "git edit: exec 1234567" 0 "merge side: Fast-forward" 0 "git edit: exec 1234567 [peer]" 1; do
	git reset -q --hard "$BA_WAS"
	git checkout -q --detach && _ST_PZ_C d.txt "d landed" "BA landed" && BA_TIP=$(git rev-parse HEAD)
	git reset -q --hard HEAD~1 && _ST_PZ_C d.txt "d again" "BA again" && BA_NEW=$(git rev-parse HEAD)
	git update-ref -m "$BA_HOW" refs/heads/main "$BA_TIP" && git switch -q main
	_ST_RUN --exec --base="$BA_TIP" -- git reset -q --hard "$BA_NEW"
	_ST_EQ "one built before that tip got there by '$BA_HOW' ${${${BA_WANT:#0}:+refuses}:-lands}" "$RC" "$BA_WANT"
done
unfunction _BA_BUILD _BA_LOG
cd "$TMP/repo"
