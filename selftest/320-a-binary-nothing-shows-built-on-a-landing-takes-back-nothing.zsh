# A binary differing from what another caller landed takes back nothing where nothing
# shows it was built on that – a put from elsewhere, a checkout no sync brought along –
# refusing with `--base` for an edit made on the landed version, while one in a checkout
# a sync brought past the landing lands
_ST_SCENARIO "\e[1;96m[320] a binary nothing shows built on a landing takes back nothing\e[0m"
local BU_T

# Makes and enters repo <name>: `img.bin` and a peer's landing of a change to it – sets `BU_T`
_BU320_REPO () {
	# Args: <name>
	_ST_PZ_NEW "$1"
	printf 'BIN\0base-%04d\n' {1..50} > img.bin && git add img.bin && git commit -qm "BU base"
	printf 'BIN\0base-%04d\n' {1..50} > "$TMP/bu-stale.bin"
	printf 'BIN\0base-%04d\n' {1..50} | sed 's/base-0040/peer-0040/' > "$TMP/bu-peer.bin"
	GIT_EDIT_ACTOR=bu-peer _ST_RUN --commit --text "BU peer" --put "img.bin=$TMP/bu-peer.bin"
	BU_T=$(git rev-parse HEAD)
}
export GIT_EDIT_ACTOR=bu-self

_BU320_REPO bu1
sed 's/base-0003/mine-0003/' "$TMP/bu-stale.bin" > "$TMP/bu-mine.bin"
_ST_RUN --commit --text "BU stale put" --put "img.bin=$TMP/bu-mine.bin"
_ST_EQ "a put of a copy made before the landing refuses" "$RC:$(git rev-parse HEAD)" "1:$BU_T"
_ST_OUT_HAS "naming it" "img\.bin – bu-peer's commit run .*, nothing showing the binary you took was built on what landed"
_ST_OUT_HAS "and --base for edits made on the landed version" "Your img\.bin differs from what landed, a binary no merge reads, and nothing shows it was built on that – where you made your edits on the tip's copy, pass --base as above"
git show HEAD:img.bin | sed 's/base-0003/mine-0003/' > "$TMP/bu-mine.bin"
_ST_RUN --commit --text "BU put on the tip's copy" --put "img.bin=$TMP/bu-mine.bin"
_ST_EQ "as does one made on the tip's copy, nothing telling" "$RC:$(git rev-parse HEAD)" "1:$BU_T"
_ST_RUN --commit --text "BU put on the tip's copy" --base="$BU_T" --put "img.bin=$TMP/bu-mine.bin"
_ST_EQ "which --base lets through, keeping what landed" "$RC:$(git show HEAD:img.bin | grep -ac -e mine-0003 -e peer-0040)" "0:2"

# The checkout's file, brought along by the landing's sync, then edited
_BU320_REPO bu2
sed -i.orig 's/base-0003/mine-0003/' img.bin && rm -f img.bin.orig
_ST_RUN --commit --text "BU whole" -- img.bin
_ST_EQ "a binary a sync brought past the landing, committed whole, lands" "$RC:$(git show HEAD:img.bin | grep -ac -e mine-0003 -e peer-0040)" "0:2"

# The same with no mark telling – a checkout an older git-edit left, say
_BU320_REPO bu3
rm -f .git/git-edit-brought
sed -i.orig 's/base-0003/mine-0003/' img.bin && rm -f img.bin.orig
_ST_RUN --commit --text "BU whole unmarked" -- img.bin
_ST_EQ "while one no mark shows brought along refuses" "$RC:$(git rev-parse HEAD)" "1:$BU_T"
export GIT_EDIT_ACTOR=
unfunction _BU320_REPO
cd "$TMP/repo"
