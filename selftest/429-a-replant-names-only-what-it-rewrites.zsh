# A replant onto another line of its upstream names only what it rewrites – the upstream's own
# commits it takes off the branch keep what they carry:
# • Refused while pushed, for what the unpublished branch loses, not as a rewrite of pushed history
# • A tag, a branch, a signature and a note below the fork go unnamed once it lands, resumed too
# • The same on the branch's own commits are named as before
_ST_SCENARIO "\e[1;96m[429] a replant names only what it rewrites\e[0m"
local RN_FORK RN_WT
# Re-makes <branch>'s tip with a forged signature header – read raw, never verified
_RN_SIGN () {
	git cat-file commit "$1" | awk '{ print } /^committer /{ print "gpgsig -----BEGIN PGP SIGNATURE-----"; print " selftest-only, never verified"; print " -----END PGP SIGNATURE-----" }' > "$TMP/rn-raw"
	git update-ref "refs/heads/$1" "$(git hash-object -w -t commit "$TMP/rn-raw")"
}
# Builds upstream's master and maint on the remote alone, the topic forked from master's tip
# with a branch left at the fork – maint's own `t.txt` given, the topic's first commit conflicts
_RN_REPO () {
	# Args: <name> [<maint's t.txt>]
	_ST_PZ_NEW "$1"
	git init -q --bare "$TMP/$1.git" && git remote add origin "$TMP/$1.git"
	_ST_PZ_C base.txt base "RN base"
	if [ -n "$2" ]; then
		git switch -q -c m && _ST_PZ_C t.txt "$2" "RN M1" && git push -q origin m:maint && git switch -q main && git branch -q -D m
	else
		git push -q origin main:maint
	fi
	_ST_PZ_C u.txt u1 "RN U1" && git tag -a -m rc v2-rc0
	_ST_PZ_C u.txt u2 "RN U2" && _RN_SIGN main && git notes add -m "upstream's note" main
	git push -q origin main:master
	RN_FORK=$(git rev-parse main)
	git switch -q -c topic && git branch -q -D main && git branch up "$RN_FORK"
	_ST_PZ_C t.txt t1 "RN T1" && git tag t-own && git branch t-wip && git notes add -m "own note"
	_ST_PZ_C t.txt t2 "RN T2" && _RN_SIGN topic
}
_RN_REPO rn
_ST_RUN --onto=origin/maint --base="$RN_FORK"
_ST_EQ "a replant taking the upstream's pushed commits off refuses" "$RC" "1"
_ST_OUT_HAS "naming what the unpublished topic would lose" "Taking it off drops published work from topic"
_ST_OUT_LACKS "not a rewrite of pushed history" "Rewriting pushed history"
_ST_RUN --onto=origin/maint --base="$RN_FORK" --allow-pushed
_ST_EQ "allowed, it lands the topic's own commits on maint" \
	"$RC:$(git log --format=%s origin/maint..topic | paste -sd'|' -)" "0:RN T2|RN T1"
_ST_OUT_LACKS "the upstream's tag unnamed" "Tag v2-rc0"
_ST_OUT_LACKS "a branch at the fork unnamed" "^Branch up "
_ST_OUT_HAS "the topic's own tag named as before" "^Tag t-own points into the rewritten span"
_ST_OUT_HAS "and its own branch" "^Branch t-wip points into the rewritten span"
_ST_OUT_HAS "its own signature counted alone" "carried 1 signature(s)"
_ST_OUT_HAS "and its own note alone" "Notes stayed on 1 replaced commit(s)"
# Landed by a resume, the fork its pause recorded bounds the same
_RN_REPO rr mine
GIT_EDIT_NO_SELF_RESOLVE=1 _ST_RUN --onto=origin/maint --base="$RN_FORK" --allow-pushed
_ST_EQ "a replant stopping on the topic's first commit pauses" "$RC" "2"
RN_WT=$(_ST_PZ_WT)
_ST_RESOLVE "${RN_WT:-$ST_NO_WT}" t.txt t1
_ST_RUN --continue
_ST_EQ "resumed, it lands" "$RC:$(git log --format=%s origin/maint..topic | paste -sd'|' -)" "0:RN T2|RN T1"
_ST_OUT_LACKS "the upstream's tag unnamed at the resume" "Tag v2-rc0"
_ST_OUT_LACKS "nor its branch at the fork" "^Branch up "
_ST_OUT_HAS "the topic's own tag named" "^Tag t-own points into the rewritten span"
_ST_OUT_HAS "its own signature counted alone" "carried 1 signature(s)"
_ST_OUT_HAS "and its own note alone" "Notes stayed on 1 replaced commit(s)"
