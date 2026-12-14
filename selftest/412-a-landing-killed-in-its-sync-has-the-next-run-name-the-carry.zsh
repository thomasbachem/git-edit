# A landing SIGKILLed in its checkout's sync, past the move's hold that re-synced the index, leaves
# no entry stranded to tell by – the next run names the checkout it never brought along all the same
# – a stand-in git holds the sync's first diff for the kill:
# • Its adoption names the stop and the carry, which brings the checkout along, a run after silent
# • One killed past its sync, the checkout's mark on the new tip, is adopted silently, the mark kept
_ST_SCENARIO "\e[1;96m[412] a landing killed in its sync has the next run name the carry\e[0m"
local KS_X KS_OLD KS_NEW KS_P KS_DEAD KS_BROUGHT
local -i KS_I

# Makes repo `pz-<name>` with `x` to drop on top of `a`, `o` above it
_P412_REPO () {
	# Args: <name>
	_ST_PZ_NEW "$1"
	_ST_PZ_C a a "KS a"
	_ST_PZ_C x x "KS x"
	KS_X=$(git rev-parse HEAD)
	_ST_PZ_C o o "KS o"
	KS_OLD=$(git rev-parse HEAD)
}

# Killed at the sync's first diff, once the branch moved – its index re-synced by the hold already
_P412_REPO ks1
mkdir -p "$TMP/ks-bin"
{
	print -r -- '#!/bin/sh'
	print -r -- 'case " $* " in *" diff --ignore-submodules=dirty -z --name-only --no-renames"*)'
	print -r -- "	if [ -e ${(q)TMP}/ks-arm ] && [ \"\$(${(q)commands[git]} -C ${(q)PWD} rev-parse main)\" != $KS_OLD ]; then"
	print -r -- "		rm -f ${(q)TMP}/ks-arm; : > ${(q)TMP}/ks-in; ${(q)TMP}/st-hold ${(q)TMP}/ks-go; exit 1"
	print -r -- '	fi ;;'
	print -r -- 'esac'
	print -r -- "exec ${(q)commands[git]} \"\$@\""
} > "$TMP/ks-bin/git"
chmod +x "$TMP/ks-bin/git"
rm -f "$TMP/ks-in" "$TMP/ks-go"
: > "$TMP/ks-arm"
PATH="$TMP/ks-bin:$PATH" GIT_EDIT_ACTOR=A GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" -d "$KS_X" </dev/null >/dev/null 2>&1 &
KS_P=$!
KS_I=0; until [ -e "$TMP/ks-in" ] || ! kill -0 $KS_P 2>/dev/null || (( ++KS_I > 1200 )); do sleep 0.1; done
kill -9 $KS_P
wait $KS_P
: > "$TMP/ks-go"
KS_NEW=$(git rev-parse main)
_ST_EQ "a drop killed in its sync moved the branch, x left in the checkout, nothing staged" \
	"$([ "$KS_NEW" != "$KS_OLD" ] && echo moved):$([ -e x ] && echo x):$(git diff --cached --name-only HEAD)" "moved:x:"
_ST_RUN --status
_ST_OUT_HAS "the next run names the stop" \
	"^A run moved main but was stopped before bringing its checkout along: drop ${KS_X:0:7} by A (${KS_OLD:0:7} → ${KS_NEW:0:7})\$"
_ST_OUT_HAS "and the carry bringing its checkout along" "^Its checkout was not brought along – bring it along with: git edit --carry\$"
_ST_RUN --carry
_ST_EQ "which brings it along, x gone" "$RC:$([ -e x ] && echo x):$(git status --porcelain)" "0::"
_ST_RUN --status
_ST_OUT_LACKS "a run after names it no more" 'was stopped before'

# Killed past its sync – the checkout's mark on the new tip, the re-sync owed by a run that is gone
_P412_REPO ks2
_ST_RUN -d "$KS_X"
KS_NEW=$(git rev-parse main)
KS_BROUGHT=$(<.git/git-edit-brought)
sh -c 'exit 0' &
KS_DEAD=$!
wait $KS_DEAD
print -r -- "refs/heads/main $KS_OLD $KS_NEW $KS_DEAD -" > .git/git-edit-resynced
_ST_RUN --status
_ST_OUT_HAS "a run killed past its sync is adopted" "^No operation in flight"
_ST_OUT_LACKS "silently, naming no carry" 'was stopped before\|not brought along\|left behind'
_ST_EQ "its checkout's mark kept on the new tip, the re-sync marked done" \
	"$(<.git/git-edit-brought):$(head -1 .git/git-edit-resynced)" "${KS_BROUGHT}:refs/heads/main $KS_OLD $KS_NEW"
cd "$TMP/repo"
