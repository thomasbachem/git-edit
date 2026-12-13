# A run's trailer names the move it made, as its journal and Undo line do – never a commit another
# caller lands on top right after its move, which the branch holds by the time the trailer prints
# • Each of reword, records reword, resquash, drop, squash, a gated drop's resume and `--commit`
# • The peer's commit stays on top, neither named nor taken back
_ST_SCENARIO "\e[1;96m[389] a trailer names the run's own move, never a peer's commit on top\e[0m"
local TO_GIT=$(whence -p git) TO_J TO_OLD
mkdir -p "$TMP/to-shim"
# Lands one commit on main right after the first `update-ref` moving it off the tip `arm` holds
cat > "$TMP/to-shim/git" <<TO_SHIM
#!/bin/sh
case " \$* " in *" update-ref "*) ;; *) exec "$TO_GIT" "\$@" ;; esac
"$TO_GIT" "\$@"
RC=\$?
if [ -s "$TMP/to-shim/arm" ]; then
	T=\$("$TO_GIT" -C "$TMP/pz-to" rev-parse -q --verify refs/heads/main)
	if [ "\$T" != "\$(cat "$TMP/to-shim/arm")" ]; then
		: > "$TMP/to-shim/arm"
		G="$TO_GIT -C $TMP/pz-to"
		B=\$(echo peer | \$G hash-object -w --stdin)
		TR=\$( { \$G ls-tree "\$T"; printf '100644 blob %s\tpeer-%s.txt\n' "\$B" "\$T"; } | \$G mktree)
		P=\$(\$G commit-tree "\$TR" -p "\$T" -m "TO peer" </dev/null)
		\$G update-ref -m "commit: TO peer" refs/heads/main "\$P" "\$T" && echo "\$P" > "$TMP/to-shim/peer"
	fi
fi
exit \$RC
TO_SHIM
chmod +x "$TMP/to-shim/git"
# Runs git edit <argument>... with the peer armed – its move journaled, the peer on top of it
_TO_RUN () {
	# Args: <label> <git edit argument>...
	local L=$1 PEER
	shift
	TO_OLD=$(git rev-parse main)
	rm -f "$TMP/to-shim/peer"
	print -r -- "$TO_OLD" > "$TMP/to-shim/arm"
	PATH="$TMP/to-shim:$PATH" _ST_RUN "$@"
	PEER=$(cat "$TMP/to-shim/peer" 2>/dev/null)
	TO_J=$(tail -1 .git/git-edit-journal | cut -d' ' -f2-4)
	_ST_EQ "$L lands, a peer's commit right on top of its move" \
		"$RC:$(git rev-parse main):$(git rev-parse -q --verify "main~1"):${TO_J%% *}" "0:${PEER:-no peer}:${TO_J##* }:refs/heads/main"
	_ST_EQ "its trailer names its own move, as journaled" "${OUT##*$'\n'}" "git-edit: ok – ${TO_J% * *} moved ${${TO_J#* }% *} → ${TO_J##* }"
	_ST_OUT_HAS "as its Undo line does" "^Undo: .* refs/heads/main ${${TO_J#* }% *} ${TO_J##* })\$"
	# Back to the run's own tip, so the next run names what this one made
	git reset -q --hard "${TO_J##* }"
}
_ST_PZ_NEW to
for TO_J in a b c d e f g h; do _ST_PZ_C "$TO_J.txt" "$TO_J" "TO $TO_J"; done
_TO_RUN "a reword" -M --text "TO b2" HEAD~3
_TO_RUN "a records reword" -M --text "--- $(git rev-parse HEAD~3)"$'\n'"TO b3"
_TO_RUN "a resquash" -S HEAD~3 HEAD~2
_TO_RUN "a drop" -d -y HEAD~2
_TO_RUN "a squash" -y -s="$(git rev-parse HEAD~3)" HEAD~2
# As a mode passing its own tip always did
print -r -- z > z.txt
_TO_RUN "a --commit" --commit --text "TO z" -- z.txt
# A resume lands through its own path – the gate it paused at waved through
_ST_RUN -d -y --verify=false HEAD~1
_ST_EQ "a gated drop pauses" "$RC" "2"
_TO_RUN "its resume" --no-verify --continue
# With no peer, the move made is where the branch stands
TO_OLD=$(git rev-parse main)
_ST_RUN -M --text "TO top" HEAD
_ST_EQ "a run no peer follows names the branch's tip" "${OUT##*$'\n'}" "git-edit: ok – refs/heads/main moved $TO_OLD → $(git rev-parse main)"

unfunction _TO_RUN
cd "$TMP/repo"
