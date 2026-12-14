# A stale SHA a tag still holds resolves where the branch is known to have held it – by its reflog,
# else by the journal of the run that rewrote it:
# • A repo keeping no reflog, and one whose rewritten entries gc expired, resolve by the journal
# • Where neither tells, it refuses saying so, naming the copy here – never as a commit never held
_ST_SCENARIO "\e[1;96m[415] a stale SHA a tag holds resolves where the journal places it\e[0m"
local SR_B SR_HEAD
# Builds A B C, v1 tagging B – <off> keeping no reflog
_SR_REPO () {
	# Args: <name> [off]
	_ST_PZ_NEW sr$1
	[ -n "$2" ] && git config core.logAllRefUpdates false
	_ST_PZ_C a a "SR A" && _ST_PZ_C b b "SR B" && _ST_PZ_C c c "SR C"
	SR_B=$(git rev-parse HEAD~1)
	git tag v1 "$SR_B"
}

_SR_REPO 1 off
_ST_RUN -M --text "SR A reworded" HEAD~2
_ST_EQ "a repo keeping no reflog rewords A, B stale" "$RC:$(git reflog show main 2>/dev/null | wc -l | tr -d ' ')" "0:0"
_ST_RUN -M --text "SR B reworded" "$SR_B"
_ST_EQ "resolves the B v1 holds through the journal" "$RC:$(git log -1 --format=%s HEAD~1)" "0:SR B reworded"
_ST_OUT_HAS "as its current identity" 'current identity'

_SR_REPO 2
_ST_RUN -M --text "SR A reworded" HEAD~2
git reflog expire --expire-unreachable=now refs/heads/main
_ST_RUN -M --text "SR B reworded" "$SR_B"
_ST_EQ "and so does one whose rewritten entries gc expired" "$RC:$(git log -1 --format=%s HEAD~1)" "0:SR B reworded"

# Rewritten by git itself, so no journal holds the old B
_SR_REPO 3 off
git rebase -q --force-rebase --root
SR_HEAD=$(git rev-parse HEAD)
_ST_RUN -M --text "SR B reworded" "$SR_B"
_ST_EQ "where neither reflog nor journal tells, it refuses" "$RC:$(git rev-parse HEAD)" "1:$SR_HEAD"
_ST_OUT_HAS "saying so, naming the copy" "^git-edit: error – Commit ${SR_B:0:7} (SR B) is on v1, and neither main's reflog, empty, nor the journal of its moves tells whether a rewrite here orphaned it – $(git rev-parse --short=12 HEAD~1) here is a copy of it (identical diff)\$"
_ST_OUT_LACKS "never as never held" 'never in main'
_ST_RUN -M --text "SR B reworded" HEAD~1
_ST_EQ "the copy named, it lands" "$RC:$(git log -1 --format=%s HEAD~1)" "0:SR B reworded"

_SR_REPO 4
git rebase -q --force-rebase --root
git reflog expire --expire=now --all
_ST_PZ_C d d "SR D"
SR_HEAD=$(git rev-parse HEAD)
_ST_RUN -M --text "SR B reworded" "$SR_B"
_ST_EQ "a reflog starting past it refuses too" "$RC:$(git rev-parse HEAD)" "1:$SR_HEAD"
_ST_OUT_HAS "saying so" "is on v1, and neither main's reflog, starting past it, nor the journal of its moves tells whether a rewrite here orphaned it – $(git rev-parse --short=12 HEAD~2) here is a copy of it (identical diff)\$"
unset -f _SR_REPO
cd "$TMP/repo"
