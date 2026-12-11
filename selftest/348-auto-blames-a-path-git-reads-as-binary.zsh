# Auto blames a path git reads as binary – a `-diff` attribute or a NUL –
# as it does any other, never passing a rewrite of old lines off as pure additions
_ST_SCENARIO "\e[1;96m[348] auto blames a path git reads as binary\e[0m"
local AB_HOW AB_Z AB_2
for AB_HOW in attr nul; do
	_ST_PZ_NEW "ab-$AB_HOW"
	AB_Z='' AB_2=B
	[ "$AB_HOW" = attr ] && print 'f -diff' > .git/info/attributes
	# A NUL on the line no commit here rewrites makes git read every version as binary
	[ "$AB_HOW" = nul ] && AB_Z='\0'
	printf '1\n2\n3\n4\n%b\n' "$AB_Z" > f && git add f && git commit -qm "AB add"
	git update-ref refs/remotes/origin/main HEAD
	printf '1\nB\n3\n4\n%b\n' "$AB_Z" > f && git commit -qam "AB write B"
	printf '1\nB\n3\nC\n%b\n' "$AB_Z" > f && git commit -qam "AB write C"
	_ST_EQ "git reads f as binary ($AB_HOW)" "$(git diff --numstat HEAD~1 HEAD -- f | cut -f1)" "-"
	# The newest commit touching f is "AB write C", but the edited line is B's – a real binary
	# can't fold behind C without a conflict, as with B named, so the attribute alone shows it
	if [ "$AB_HOW" = attr ]; then
		printf '1\nB-fixed\n3\nC\n\n' > f && git add f
		_ST_RUN --amend-into=auto
		_ST_EQ "a fix to B's line folds into B" "$RC:$(git show HEAD~1:f | sed -n 2p):$(git log -1 --format=%s)" "0:B-fixed:AB write C"
		_ST_OUT_HAS "on line-level evidence" 'last touched the staged lines'
		AB_2=B-fixed
	fi
	# A fix to a line only the pushed commit wrote is refused, as for a text path
	printf '1\n%s\n3-fixed\nC\n%b\n' "$AB_2" "$AB_Z" > f && git add f
	_ST_RUN --amend-into=auto
	_ST_EQ "a fix to the pushed commit's line refused ($AB_HOW)" "$RC:$(git log -1 --format=%s)" "1:AB write C"
	_ST_OUT_HAS "naming the pushed commit ($AB_HOW)" 'last touched by a pushed commit'
done
cd "$TMP/repo"
