# A carry that leaves a path as it was takes its entry still as before to what landed, as a sync
# does, so the edits read as changes to that, never as a staged revert of the landing:
# • A path under a file of the caller's where its directory goes
# • A file no text merge takes, kept on record – staging as neither side has it left, named
# • A file in a directory the carry can't write to, kept on record too
_ST_SCENARIO "\e[1;96m[407] a carry leaving a path stages no revert of it\e[0m"
local KR_OLD KR_PEER KR_REC

_ST_PZ_NEW kr
mkdir d ro
for KR_REC in d/x f.dat p.dat ro/g; do print -l {1..10} > "$KR_REC"; done
print -r -- '*.dat -merge' > .gitattributes
git add -A && git commit -qm "KR base"
KR_OLD=$(git rev-parse HEAD)
git checkout -q -b topic
for KR_REC in d/x f.dat p.dat ro/g; do sed 's/^2$/x/' "$KR_REC" > x && mv x "$KR_REC"; done
git commit -qam "KR topic" && git checkout -q main
rm -r d && print mine > d
for KR_REC in f.dat p.dat ro/g; do print mine >> "$KR_REC"; done
KR_PEER=$(print PEER | git hash-object -w --stdin)
git update-index --cacheinfo "100644,${KR_PEER},p.dat"
chmod 555 ro
git update-ref refs/heads/main topic "$KR_OLD"
_ST_RUN --carry="$KR_OLD"
_ST_EQ "the carry leaves them, naming them" "$RC" "1"
_ST_EQ "no staged revert, a peer's staging kept" "$(git diff --cached --name-only | tr '\n' ' '):$(git ls-files -s -- p.dat | cut -d' ' -f2)" "p.dat :$KR_PEER"
_ST_EQ "the paths left as they were" "$(cat d):$(tail -1 f.dat):$(tail -1 ro/g)" "mine:mine:mine"
_ST_OUT_HAS "the path under the caller's file named" 'd/x – your file d stands where its directory goes'
_ST_OUT_HAS "the file no text merge takes named" 'f\.dat – no text merge[,;]'
_ST_OUT_HAS "the peer's staging named" 'p\.dat – no text merge, staged as neither side has it'
KR_REC=$(cut -f2 "$(git rev-parse --git-path git-edit-unbrought)" 2>/dev/null | sort | tr '\n' ' ')
# Root writes into any directory, so the file there merges
if [ -w ro ]; then
	_ST_EQ "the file no text merge takes kept on record" "$KR_REC" "f.dat p.dat "
else
	_ST_OUT_HAS "the file it can't write named" 'ro/g – not writable'
	_ST_EQ "both kept on record" "$KR_REC" "f.dat p.dat ro/g "
fi
chmod 755 ro
cd "$TMP/repo"
