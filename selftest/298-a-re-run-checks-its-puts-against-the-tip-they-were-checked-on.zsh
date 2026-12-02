# A put or removal without `--base` losing the race re-runs checked against the tip its lost run
# checked it against, as a commit made outside git-edit is no landing the guard reads:
# • One the winner changed refuses there, naming that tip – the winner's line kept
# • One the winner left alone lands on the re-run
# • A `--base` given is the one checked, as before
_ST_SCENARIO "\e[1;96m[298] a re-run checks its puts against the tip they were checked on\e[0m"
local PB_TIP

# Makes a repo holding `f.txt` and `g.txt`, a put of `f.txt` built on its tip with line two
# changed, and a gate committing <file>'s line six changed, outside git-edit, on its first run
_PB_NEW () {
	# Args: <repo name> <file the peer changes>
	_ST_PZ_NEW "$1"
	print -rl -- one two three four five six seven > f.txt
	print -rl -- one two three four five six seven > g.txt
	git add f.txt g.txt && git commit -qm F
	PB_TIP=$(git rev-parse HEAD)
	git show HEAD:f.txt | sed 's/^two$/TWO-mine/' > "$TMP/pb-$1.put"
	cat > "$TMP/pb-race.sh" <<RACE
#!/bin/sh
[ -e "$TMP/pb-$1.fired" ] && exit 0
: > "$TMP/pb-$1.fired"
cd "$TMP/pz-$1" || exit 1
B=\$(git show HEAD:$2 | sed 's/^six\$/SIX-peer/' | git hash-object -w --stdin)
GIT_INDEX_FILE="$TMP/pb-$1.idx" git read-tree HEAD
GIT_INDEX_FILE="$TMP/pb-$1.idx" git update-index --cacheinfo "100644,\$B,$2"
git update-ref -m "commit: peer" refs/heads/main "\$(git commit-tree -p HEAD -m peer "\$(GIT_INDEX_FILE="$TMP/pb-$1.idx" git write-tree)")" HEAD
RACE
	chmod +x "$TMP/pb-race.sh"
}
export GIT_EDIT_NO_RERUN=

_PB_NEW pb1 f.txt
_ST_RUN --commit --text mine --verify="$TMP/pb-race.sh" --put f.txt="$TMP/pb-pb1.put"
_ST_EQ "a put the winner changed refuses on its re-run, the winner's line kept" \
	"$RC:$(git log --format=%s | tr '\n' ,):$(git show HEAD:f.txt | tr '\n' ' ')" "1:peer,F,:one two three four five SIX-peer seven "
_ST_OUT_HAS "losing the race once" '^Lost the race – .* re-run 1 of 2'
_ST_OUT_HAS "naming the tip it was checked against" \
	"^git-edit: error – f.txt: changed between ${PB_TIP:0:9}, the tip it was checked against before losing the race, and the tip [0-9a-f]\{9\} "
_ST_OUT_HAS "with the put's remedy" 'Rebuild it from the tip'

_PB_NEW pb2 f.txt
_ST_RUN --commit --text mine --verify="$TMP/pb-race.sh" --rm f.txt
_ST_EQ "as does a removal" "$RC:$(git log --format=%s | tr '\n' ,):$(git ls-tree --name-only HEAD | tr '\n' ,)" "1:peer,F,:f.txt,g.txt,"

_PB_NEW pb3 g.txt
_ST_RUN --commit --text mine --verify="$TMP/pb-race.sh" --put f.txt="$TMP/pb-pb3.put"
_ST_EQ "a put of a file the winner left alone lands on its re-run" \
	"$RC:$(git log --format=%s | tr '\n' ,):$(git show HEAD:f.txt | sed -n 2p):$(git show HEAD:g.txt | sed -n 6p)" "0:mine,peer,F,:TWO-mine:SIX-peer"

_PB_NEW pb4 f.txt
_ST_RUN --commit --text mine --verify="$TMP/pb-race.sh" --base="$PB_TIP" --put f.txt="$TMP/pb-pb4.put"
_ST_EQ "a --base given refuses as before" "$RC:$(git log -1 --format=%s)" "1:peer"
_ST_OUT_HAS "naming that --base" "^git-edit: error – f.txt: changed between --base ${PB_TIP:0:9} and the tip "

export GIT_EDIT_NO_RERUN=1
unfunction _PB_NEW
cd "$TMP/repo"
