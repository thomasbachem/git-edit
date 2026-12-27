# An `--exec` taking commits off the branch says what became of them, its gate at each it changed:
# • A history built elsewhere – a fold, a binary changed, a reword, a move, a drop, one retyped
#   and one added – is counted, each commit changed or gone by name
# • Lines another commit shifted, or changed beside its own, leave a commit the same
# • Its gate runs at the changed, at one now directly below what came before it and at the tip,
#   a refusal saying the same counts, as does a dry run
# • Past 25 the gate stays at the first and the tip, and past 3000 none is compared
# • One adding on top, a placement and a `--commit` say nothing, having replaced nothing of note
_ST_SCENARIO "\e[1;96m[439] an exec says what became of the commits it replaced\e[0m"
local XR_OLD XR_NEW XR_COUNTS XR_LOG=$TMP/xr.log
_ST_PZ_NEW xr
print -l {1..20} > f && git add f && git commit -qm "XR base"
{ print top; print -l {1..20}; } > f && git commit -qam "XR one"
sed -i.b 's/^15$/fifteen/' f && rm f.b && git commit -qam "XR two"
_ST_PZ_C g g "XR three" && printf 'a\0one' > bin && git add bin && git commit -qm "XR four"
_ST_PZ_C h h "XR five" && _ST_PZ_C i i "XR six" && _ST_PZ_C j j "XR seven" && _ST_PZ_C k k "XR eight"
XR_OLD=$(git rev-parse HEAD)
# Settings of the caller's no comparison may rest on
git config color.ui always && git config diff.noprefix true && git config diff.xr.textconv false && print -r -- "* diff=xr" > .git/info/attributes

# One takes in a change above and beside another's own, four's binary another, six goes before five,
# seven goes, eight is retyped with a change and three takes another message
git switch -q --detach main~8
{ print top; print more; print -l {1..12} thirteen {14..20}; } > f && git commit -qa -C main~7
git cherry-pick main~6 >/dev/null 2>&1 && git cherry-pick main~5 >/dev/null 2>&1 && git commit -q --amend -m "XR three, reworded"
printf 'a\0two' > bin && git add bin && git commit -q -C main~4
git cherry-pick main~2 main~3 >/dev/null 2>&1
_ST_PZ_C k k2 "XR eight" && _ST_PZ_C l l "XR nine"
XR_NEW=$(git rev-parse HEAD)
XR_COUNTS="8 commit(s): 3 the same, 3 changed, 1 in message or author alone, 1 gone – 1 added, their order changed at 1 place(s)"
git switch -q main
_ST_RUN --exec --base="$XR_OLD" --dry-run -- git reset -q --hard "$XR_NEW"
_ST_OUT_HAS "a dry run says what it would replace" "^Would replace $XR_COUNTS\$"
_ST_EQ "naming the changed and the gone" "$(grep -E '^  (changed|gone): ' <<<"$OUT" | sed 's/: [0-9a-f]* /: /' | tr '\n' '|')" \
	"  changed: XR one|  changed: XR four|  changed: XR eight|  gone: XR seven|"
_ST_OUT_HAS "its last line too" "^git-edit: ok – dry run built $XR_NEW on $XR_OLD, refs/heads/main unchanged – [0-9a-f]* (XR seven) gone\$"
_ST_RUN --exec --base="$XR_OLD" --verify='test "$(git log -1 --format=%s)" != "XR six"' -- git reset -q --hard "$XR_NEW"
_ST_EQ "its gate runs at a moved commit" "$RC:$(git rev-parse HEAD)" "1:$XR_OLD"
_ST_OUT_HAS "a refused one saying it too" "^It would replace $XR_COUNTS\$"
_ST_RUN --exec --base="$XR_OLD" --verify="git log -1 --format=%s >> ${(q)XR_LOG}" -- git reset -q --hard "$XR_NEW"
_ST_EQ "the landing lands" "$RC:$(git rev-parse HEAD)" "0:$XR_NEW"
_ST_OUT_HAS "saying what it replaced" "^Replaced $XR_COUNTS\$"
_ST_OUT_HAS "its last line the gone" "^git-edit: ok – refs/heads/main moved $XR_OLD → $XR_NEW – [0-9a-f]* (XR seven) gone\$"
_ST_EQ "its gate at the changed, the moved and the tip" "$(tr '\n' '|' < "$XR_LOG")" "XR one|XR four|XR six|XR eight|XR nine|"

# A rebase in the run, dropping two
_ST_RUN --exec -- git rebase -q --onto HEAD~3 HEAD~1
_ST_OUT_HAS "a rebase's drops are counted" "^Replaced 3 commit(s): 1 the same, 0 changed, 2 gone\$"
_ST_OUT_HAS "each by its commit" "^  gone: [0-9a-f]* XR eight\$"
_ST_OUT_HAS "the last line telling how many" "^git-edit: ok – .* – [0-9a-f]* (XR five) gone and 1 more\$"

# What replaces nothing, or names it itself
_ST_RUN --exec -- git commit -q --allow-empty -m "XR ten"
_ST_EQ "one adding on top lands" "$RC:$(git log -1 --format=%s)" "0:XR ten"
_ST_OUT_LACKS "saying nothing of it" "Replaced"
_ST_RUN --exec --after=HEAD~1 -- git commit -q --allow-empty -m "XR eleven"
_ST_EQ "as does a placement" "$RC:$(git log -2 --format=%s | tr '\n' '|')" "0:XR ten|XR eleven|"
_ST_OUT_LACKS "nor does that" "Replaced"
print m > m
_ST_RUN --commit --text "XR twelve" --after=HEAD~1 -- m
_ST_EQ "and a placed commit" "$RC:$(git log -2 --format=%s | tr '\n' '|')" "0:XR ten|XR twelve|"
_ST_OUT_LACKS "which names its own" "Replaced"

# A merge rebuilt, which no diff of its own tells
git switch -q -c xr-side HEAD~1 && _ST_PZ_C n n "XR side" && git switch -q main && git merge -q --no-ff -m "XR merge" xr-side >/dev/null 2>&1
_ST_PZ_C o o "XR thirteen"
_ST_RUN --exec -- git rebase -q --rebase-merges --force-rebase HEAD~2
_ST_OUT_HAS "a merge is left out" "^Replaced [0-9]* commit(s): [0-9]* the same, 0 changed, none gone, 1 merge(s) left out\$"
_ST_OUT_LACKS "nothing gone in its last line" "^git-edit: .* gone"

# Puts <count> commits on `main`, each adding a file holding "foo", and a sweep of them
# to "bar" on `swept`, or with no file and each subject swept where <what> is `empty`
_S439_SWEEP () {
	# Args: <count> <what>
	local -i I
	_ST_PZ_C base base "XRS base"
	for (( I = 1; I <= $1; I++ )); do
		print -r -- "commit refs/heads/main"$'\n'"committer P <p@x.invalid> $(( 1112911993 + I )) +0000"$'\n'"data <<E"$'\n'"XRS $I"$'\n'E
		(( I == 1 )) && print -r -- "from refs/heads/main^0"
		[ "$2" = empty ] || print -r -- "M 100644 inline f$I"$'\n'"data <<E"$'\n'"foo $I"$'\n'E
	done | git fast-import --quiet --force
	git reset -q --hard main
	git fast-export --reference-excluded-parents "main~$1..main" | sed -e 's#refs/heads/main#refs/heads/swept#' -e 's/^foo /bar /' ${${(M)2:#empty}:+-e} ${${(M)2:#empty}:+'s/^XRS /XRT /'} | \
		git fast-import --quiet --force
}
# A sweep changing 26 commits, its gate left where it was
_ST_PZ_NEW xrs
_S439_SWEEP 26 files
XR_NEW=$(git rev-parse swept)
: > "$XR_LOG"
_ST_RUN --exec --base="$(git rev-parse HEAD)" --verify="git log -1 --format=%s >> ${(q)XR_LOG}" -- git reset -q --hard "$XR_NEW"
_ST_EQ "a sweep lands" "$RC:$(git rev-parse HEAD)" "0:$XR_NEW"
_ST_OUT_HAS "counted whole" "^Replaced 26 commit(s): 0 the same, 26 changed, none gone\$"
_ST_OUT_HAS "a dozen by name" "^  +14 more\$"
_ST_EQ "its gate at the first and the tip" "$(tr '\n' '|' < "$XR_LOG")" "XRS 1|XRS 26|"
git config core.repositoryFormatVersion 1 && git config extensions.partialClone origin
_ST_RUN --exec -- git rebase -q --onto HEAD~2 HEAD~1
_ST_OUT_HAS "a partial clone's blobs stay where they are" "^Replaced 2 commit(s), not compared in a partial clone\$"
_ST_PZ_NEW xrl
_S439_SWEEP 1501 empty
_ST_RUN --exec --base="$(git rev-parse HEAD)" -- git reset -q --hard swept
_ST_EQ "a sweep of thousands lands" "$RC:$(git log -1 --format=%s)" "0:XRT 1501"
_ST_OUT_HAS "uncompared, saying so" "^Replaced 1501 commit(s), too many to compare\$"
