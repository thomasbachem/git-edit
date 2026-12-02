# A run losing the race after reading an input from a pipe or by descriptor refuses at its loss,
# as `--text -` does – the re-run would read it drained:
# • `--edits` from a process substitution, `--put` and `--patch` from `/dev/stdin`
# • Each trailer saying nothing was applied, so run it again, nothing landed
# • `--edits` from a file still runs again and lands
_ST_SCENARIO "\e[1;96m[299] a run reading an input from a pipe never re-runs\e[0m"

# Makes a repo holding `f.txt`, `n.txt` new in the checkout,
# and a gate moving `main` by an empty peer commit on its first run
_RP_NEW () {
	# Args: <repo name>
	_ST_PZ_NEW "$1"
	_ST_PZ_C f.txt 'line one' "add f"
	print -r -- new > n.txt
	cat > "$TMP/rp-race.sh" <<RACE
#!/bin/sh
[ -e "$TMP/rp-$1.fired" ] && exit 0
: > "$TMP/rp-$1.fired"
git update-ref -m "commit: peer" refs/heads/main "\$(git commit-tree -p refs/heads/main -m peer "refs/heads/main^{tree}")"
RACE
	chmod +x "$TMP/rp-race.sh"
}
# Runs git-edit with <file> on stdin, otherwise as `_ST_RUN`
_RP_RUN_FROM () {
	# Args: <file> <arg>...
	local F=$1
	shift
	OUT=$(GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" "$@" <"$F" 2>&1)
	RC=$?
	_ST_TRAILER_LAST "$@"
}
# Checks the run refused at its first loss, nothing landed and the trailer naming the rerun
_RP_REFUSED () {
	# Args: <what was read>
	_ST_EQ "a commit reading $1 refuses at its loss, nothing landed" \
		"$RC:$(git log --format=%s | tr '\n' ,):$(git show HEAD:f.txt)" "1:peer,add f,:line one"
	_ST_OUT_LACKS "never running again" 'Lost the race'
	_ST_OUT_HAS "its trailer saying run it again" '^git-edit: error – .* – nothing landed, so run it again$'
}
export GIT_EDIT_NO_RERUN=

_RP_NEW rp1
_ST_RUN --commit --text "edit f" --verify="$TMP/rp-race.sh" --edits <(print -r -- '{"f.txt": [["line one", "line ONE"]]}') -- n.txt
_RP_REFUSED "--edits from a process substitution"
_ST_OUT_LACKS "nor blaming the caller's JSON" 'expected'

_RP_NEW rp2
print -r -- 'line ONE' > "$TMP/rp-put"
_RP_RUN_FROM "$TMP/rp-put" --commit --text "edit f" --verify="$TMP/rp-race.sh" --put f.txt=/dev/stdin
_RP_REFUSED "--put from /dev/stdin"

_RP_NEW rp3
print -r -- 'line ONE' > f.txt
git diff -- f.txt > "$TMP/rp-patch"
git checkout -q -- f.txt
_RP_RUN_FROM "$TMP/rp-patch" --commit --text "edit f" --verify="$TMP/rp-race.sh" --patch /dev/stdin
_RP_REFUSED "--patch from /dev/stdin"

_RP_NEW rp4
print -r -- '{"f.txt": [["line one", "line ONE"]]}' > "$TMP/rp-edits.json"
_ST_RUN --commit --text "edit f" --verify="$TMP/rp-race.sh" --edits "$TMP/rp-edits.json"
_ST_EQ "one reading --edits from a file runs again and lands" \
	"$RC:$(git log --format=%s | tr '\n' ,):$(git show HEAD:f.txt)" "0:edit f,peer,add f,:line ONE"
_ST_OUT_HAS "after losing the race once" '^Lost the race – .* re-run 1 of 2'

export GIT_EDIT_NO_RERUN=1
unfunction _RP_NEW _RP_RUN_FROM _RP_REFUSED
cd "$TMP/repo"
