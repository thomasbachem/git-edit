# A clean fold is built in memory, commit for commit what the rebase builds, the rebase still
# taking each one it is needed for:
# • A conflict, a change a later commit takes back and a target taken back whole
# • A hook a rebase runs, a signature wanted, a merge driver, a `diff.algorithm` of the caller's
# • A submodule folded, and attributes the span or the fold changes
_ST_SCENARIO "\e[1;96m[436] a clean fold is built in memory, alike the rebase's\e[0m"
local FM_T FM_TIP FM_K FM_NEW FM_OLD FM_REPLAY="" FM_HOW
[[ "$(LC_ALL=C git replay -h 2>&1)" == *"--advance"* ]] && FM_REPLAY=1
# Puts into `FM_HOW` which way the last run built its fold
_FM_HOW () {
	FM_HOW=none
	grep -q ' # the fold made in ' <<<"$OUT" && FM_HOW=memory
	grep -q '^GIT_EDIT_FOLD_FIXUP=' <<<"$OUT" && FM_HOW=rebase
	return 0
}
# Prints every commit above <base> as its tree, author, date and message
_FM_SPAN () {
	# Args: <base>
	git log --reverse --date=raw --format='%T %an <%ae> %ad%n%B' "$1.."
}
# Makes a repo whose commits hold a rename, an empty commit, odd authors and messages
_FM_NEW () {
	# Args: <repo name>
	_ST_PZ_NEW "$1"
	print -l {1..12} > f && git add f && git commit -qm "FM base"
	print -l {1..12} > g && git add g && git commit -qm "FM target" --author='Ä "Q" Ö <a@x.invalid>' --date='@1600000000 -0730' && FM_T=$(git rev-parse HEAD)
	git mv f moved && git commit -qm "FM renames"
	git commit -q --allow-empty -m "FM empty"
	print -l {1..11} 12b > moved && git add moved && printf 'FM last\n\n\n# kept\nno line end' | git commit -q --cleanup=verbatim -F - --author='B <b@x.invalid>'
	FM_TIP=$(git rev-parse HEAD)
}
for FM_K in one deep; do
	_FM_NEW fm-$FM_K
	[ $FM_K = deep ] && for FM_NEW in {1..8}; do _ST_PZ_C h$FM_NEW x "FM h$FM_NEW"; done
	FM_TIP=$(git rev-parse HEAD)
	print -l 1 2b {3..12} > g && git add g
	_ST_RUN --amend-into="$FM_T" -- g
	_FM_HOW
	_ST_EQ "a clean fold lands, built in memory – $FM_K" "$RC:$FM_HOW" "0:${${FM_REPLAY:+memory}:-rebase}"
	_FM_SPAN HEAD~$(( $(git rev-list --count HEAD) - 1 )) > "$TMP/fm-new"
	git update-ref refs/heads/main "$FM_TIP" && git reset -q "$FM_TIP" -- . && git add g
	GIT_EDIT_NO_REPLAY=1 _ST_RUN --amend-into="$FM_T" -- g
	_FM_HOW
	_FM_SPAN HEAD~$(( $(git rev-list --count HEAD) - 1 )) > "$TMP/fm-old"
	_ST_EQ "GIT_EDIT_NO_REPLAY keeps the rebase – $FM_K" "$RC:$FM_HOW" "0:rebase"
	_ST_CHECK "which builds the same commits – $FM_K" cmp "$TMP/fm-new" "$TMP/fm-old"
done
# At the tip and at the root, no replay above one and no parent below the other
_FM_NEW fm-ends
print x > x && git add x
_ST_RUN --amend-into="$FM_TIP" -- x
_FM_HOW
_ST_EQ "a fold into the tip" "$RC:$FM_HOW:$(git log -1 --format='%an %s'):$(git show HEAD:x)" "0:memory:B FM last:x"
print y > y && git add y
_ST_RUN --amend-into="$(git rev-list --max-parents=0 HEAD)" -- y
_FM_HOW
_ST_EQ "one into the root" "$RC:$FM_HOW:$(git rev-list --count HEAD):$(git show "$(git rev-list --max-parents=0 HEAD):y")" \
	"0:${${FM_REPLAY:+memory}:-rebase}:5:y"
# A reword in the same run
print -l 1 2b {3..12} > g && git add g
_ST_RUN --amend-into="$(git log --format=%H --grep='^FM target$')" --text "FM reworded" -- g
_FM_HOW
_ST_EQ "one rewording its target" "$RC:$FM_HOW:$(git log --format=%s | tr '\n' '|')" \
	"0:${${FM_REPLAY:+memory}:-rebase}:FM last|FM empty|FM renames|FM reworded|FM base|"
# A failing gate pauses it, its resume landing what it built
print -l 1 2c {3..12} > g && git add g
_ST_RUN --amend-into="$(git log --format=%H --grep='^FM reworded$')" --verify="test -e '$TMP/fm-gate'" -- g
_ST_EQ "a failing check pauses it" "$RC:$(git log -1 --format=%s)" "2:FM last"
: > "$TMP/fm-gate"
_ST_RUN --continue
_ST_EQ "its resume lands" "$RC:$(git show "$(git log --format=%H --grep='^FM reworded$'):g" | sed -n 2p)" "0:2c"

# What needs the rebase gets it
_ST_PZ_NEW fm-cf
_ST_PZ_C a a1 "FC a" && _ST_PZ_C a a2 "FC later"
print a3 > a && git add a
_ST_RUN --amend-into=HEAD~1 -- a
_FM_HOW
_ST_EQ "a conflicting fold pauses in the rebase" "$RC:$FM_HOW" "2:rebase"
_ST_RUN --abort
_ST_PZ_NEW fm-em
print -l {1..9} > a && git add a && git commit -qm "FE base"
print -l {1..8} 9a > a && git commit -qam "FE target"
_ST_PZ_C b b "FE last"
print -l {1..9} > a && git add a
_ST_RUN --amend-into=HEAD~1 -- a
_FM_HOW
_ST_EQ "one taking its target's whole change back is refused as before" "$RC:$FM_HOW" "1:rebase"
_ST_OUT_HAS "naming the drop instead" "Drop it instead"
# A line one commit above takes out and the next puts back – every merge clean, the fold gone again,
# the first left empty where it did nothing else, which the rebase stops at
for FM_K in more empty; do
	_ST_PZ_NEW fm-back-$FM_K
	print -l {1..9} > a && git add a && git commit -qm "FB target"
	print -l {1..4} {6..9} > a && { [ $FM_K = empty ] || print more > b; } && git add . && git commit -qm "FB takes 5 out"
	print -l {1..9} > a && git commit -qam "FB puts it back"
	print -l {1..4} {6..9} > a && git add a
	GIT_EDIT_NO_REPLAY=1 _ST_RUN --amend-into=HEAD~2 -- a
	FM_OLD=$RC:$(git log -1 --format=%s)
	(( RC == 2 )) && _ST_RUN --abort
	_ST_RUN --amend-into=HEAD~2 -- a
	_FM_HOW
	_ST_EQ "one a later commit takes back ends as the rebase's – $FM_K" "$FM_HOW:$RC:$(git log -1 --format=%s)" "rebase:$FM_OLD"
	_ST_EQ "landing nothing – $FM_K" "$(git log -1 --format=%s):$(git show HEAD:a | sed -n 5p)" "FB puts it back:5"
	(( RC == 2 )) && _ST_RUN --abort
done
# Each setting the in-memory way can't honor, and each change it can't read alike
for FM_K in hook signs driver algo histogram attrs-span attrs-fold attrs-many; do
	_FM_NEW fm-$FM_K
	case $FM_K in
		hook)       printf '#!/bin/sh\necho ran >> "%s"\n' "$TMP/fm-hook" > .git/hooks/post-commit && chmod +x .git/hooks/post-commit ;;
		signs)      git config commit.gpgsign true && git config gpg.program "$TMP/fm-gpg"
			printf '#!/bin/sh\ncat >/dev/null\nprintf "\\n[GNUPG:] SIG_CREATED \\n" >&2\nprintf -- "-----BEGIN PGP SIGNATURE-----\\n\\nx\\n-----END PGP SIGNATURE-----\\n"\n' > "$TMP/fm-gpg" && chmod +x "$TMP/fm-gpg" ;;
		driver)     git config merge.fm.driver 'cat %B > %A' ;;
		algo)       git config diff.algorithm patience ;;
		histogram)  git config diff.algorithm histogram ;;
		attrs-span) _ST_PZ_C .gitattributes 'zz text' "FM attributes" ;;
	esac
	print -l 1 2b {3..12} > g && git add g
	[[ $FM_K == attrs-(fold|many) ]] && print 'zz text' > .gitattributes && git add .gitattributes
	# Past a pipe's buffer, whose reader stopping at the first match fails its writer
	if [ $FM_K = attrs-many ]; then
		FM_NEW=$(git rev-parse :g)
		for FM_TIP in {1..1500}; do print -r -- "100644 $FM_NEW"$'\t'"many/a-name-long-enough-to-fill-the-pipe-$FM_TIP"; done | git update-index --index-info
	fi
	_ST_RUN --amend-into="$FM_T"
	_FM_HOW
	FM_OLD=rebase
	[ $FM_K = histogram ] && [ -n "$FM_REPLAY" ] && FM_OLD=memory
	_ST_EQ "a fold lands – $FM_K" "$RC:$FM_HOW:$(git show "$(git log --format=%H --grep='^FM target$'):g" | sed -n 2p)" "0:$FM_OLD:2b"
	[ $FM_K = signs ] && _ST_EQ "signed" "$(git cat-file commit HEAD | grep -cE '^gpgsig(-sha256)? ')" "1"
	[ $FM_K = hook ] && _ST_CHECK "its hook run" test -s "$TMP/fm-hook"
done
_FM_NEW fm-sub
git update-index --add --cacheinfo "160000,$FM_T,sub"
_ST_RUN --amend-into="$FM_T"
_FM_HOW
_ST_EQ "a submodule's fold lands in the rebase" "$RC:$FM_HOW:$(git rev-parse HEAD:sub)" "0:rebase:$FM_T"
# Attributes as committed, never the checkout's own edits, whose union would hide a conflict
_ST_PZ_NEW fm-at
_ST_PZ_C a a1 "FA a" && _ST_PZ_C a a2 "FA later"
print 'a merge=union' > .gitattributes
print a3 > a && git add a
_ST_RUN --amend-into=HEAD~1 -- a
_ST_EQ "an uncommitted union attribute merges nothing into the target" "$RC:$(git log --format=%s | tr '\n' '|')" "2:FA later|FA a|"
_ST_RUN --abort
_ST_PZ_C a a1 "FA back"
print a3 > a && git add a
_ST_RUN --amend-into=HEAD~2 -- a
_FM_HOW
_ST_EQ "nor into a commit above it" "$RC:$FM_HOW:$(git log --format=%s | tr '\n' '|')" "2:rebase:FA back|FA later|FA a|"
_ST_RUN --abort
cd "$TMP/repo"
