# A directory of the caller's where a file was and lands again stays, its index entry taking what
# landed only where still as before, the rest named for what the index holds:
# • A sync's entry still as before takes what landed, as does one a carry finds so
# • One holding what landed already is named with the edits kept, never as left
# • A staged removal and staging as neither side has it keep the entry, named so
_ST_SCENARIO "\e[1;96m[397] a directory where a file was names what its index holds\e[0m"
local DF_HOW DF_DROP DF_OLD DF_PEER DF_LANDS

# Builds a history whose middle commit changes f, the checkout's f a directory of untracked files
_DF_REPO () {
	# Args: <name>
	_ST_PZ_NEW "df-$1"
	print -l 1 2 3 > f && git add f && git commit -qm "DF base"
	DF_LANDS=$(git rev-parse HEAD:f)
	print -l 1 2 x > f && git commit -qam "DF change"
	DF_DROP=$(git rev-parse HEAD)
	print o > o && git add o && git commit -qm "DF other"
	DF_PEER=$(print PEER | git hash-object -w --stdin)
	rm f && mkdir f && print u > f/u
}

# A sync's entry still as before, and one holding what landed already
for DF_HOW in old new; do
	_DF_REPO "$DF_HOW"
	[ $DF_HOW = new ] && git update-index --cacheinfo "100644,${DF_LANDS},f"
	_ST_RUN -d "$DF_DROP"
	_ST_EQ "a drop under a directory where a file was lands, its entry what landed ($DF_HOW)" \
		"$RC:$(git ls-files -s -- f | cut -d' ' -f2):$(cat f/u)" "0:${DF_LANDS}:u"
	_ST_OUT_HAS "named as kept as a change to that ($DF_HOW)" '^Uncommitted edits stay as they were.*: f (a directory of yours where a file was)$'
	_ST_OUT_LACKS "never as left ($DF_HOW)" '^Left as they were'
done

# A staged removal, and staging as neither side has it, stay as staged, named so
_DF_REPO gone
git rm -q --cached f
_ST_RUN -d "$DF_DROP"
_ST_EQ "a staged removal stays staged" "$RC:$(git ls-files -- f)" "0:"
_ST_OUT_HAS "named as such" '^Left as they were.*: f – a directory of yours where a file was, its removal staged$'
_DF_REPO peer
git update-index --cacheinfo "100644,${DF_PEER},f"
_ST_RUN -d "$DF_DROP"
_ST_EQ "a peer's staging stays staged" "$RC:$(git ls-files -s -- f | cut -d' ' -f2)" "0:$DF_PEER"
_ST_OUT_HAS "named as such" '^Left as they were.*: f – a directory of yours where a file was, staged as neither side has it$'

# A carry finding the entry still as before – a landing made elsewhere – takes what landed
_ST_PZ_NEW df-carry
print -l 1 2 x > f && git add f && git commit -qm "DF base"
DF_OLD=$(git rev-parse HEAD)
git checkout -q -b topic && print -l 1 2 3 > f && git commit -qam "DF topic" && git checkout -q main
DF_LANDS=$(git rev-parse topic:f)
rm f && mkdir f && print u > f/u
git update-ref refs/heads/main topic "$DF_OLD"
_ST_RUN --carry="$DF_OLD"
_ST_EQ "a carry leaves the directory, its entry taking what landed" \
	"$RC:$(git ls-files -s -- f | cut -d' ' -f2):$(cat f/u)" "1:${DF_LANDS}:u"
_ST_OUT_HAS "named as left" '^git-edit: error – Left as they were, to merge by hand: f – a directory of yours where a file was$'
cd "$TMP/repo"
