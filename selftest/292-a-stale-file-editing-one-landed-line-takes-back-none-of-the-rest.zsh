# A stale file editing one of a landing's lines takes back none of its others:
# • A put and a whole file refuse, naming their remedies – one holding the others lands
# • Repeated lines landed beside copies of themselves count as much
# • A synced file reading as lacking them, a line of its own equal to their before beside
#   them, refuses all the same, naming `--base` for edits made on top of what landed
# • A file its sync left unbrought refuses once its owner edits the conflicting line again,
#   until it holds the others too
_ST_SCENARIO "\e[1;96m[292] a stale file editing one landed line takes back none of the rest\e[0m"
local SL_B SL_T

# Makes and enters repo <name>: `f` of twenty lines and a peer's landing of lines 10 and 18
# – sets `SL_B` and `SL_T`, the tips before and after it
_SL292_REPO () {
	# Args: <name>
	_ST_PZ_NEW "$1"
	print -l {1..20} > f && git add f && git commit -qm "SL base"
	SL_B=$(git rev-parse HEAD)
	GIT_EDIT_ACTOR=sl-peer _ST_RUN --commit --text "SL peer 10+18" --edits '{"f": [["10\n", "10P\n"], ["18\n", "18P\n"]]}'
	SL_T=$(git rev-parse HEAD)
}
export GIT_EDIT_ACTOR=sl-self

_SL292_REPO sl1
print -l {1..9} 10-mine {11..20} > "$TMP/sl1-put"
_ST_RUN --commit --text "SL1 put" --put "f=$TMP/sl1-put"
_ST_EQ "a put editing one landed line, lacking the other, refuses" "$RC:$(git rev-parse HEAD)" "1:$SL_T"
_ST_OUT_HAS "naming the landing" "f – sl-peer's commit run"
_ST_OUT_HAS "and the rebuild from the tip, --base where it holds edits on top of what landed" \
	"What you put as f edits lines that landed and reads as lacking others – where it is the tip's copy (git show ${SL_T:0:12}:<path>) with only your own edits on it, restoring none of what landed replaced, pass --base as above, else rebuild it from the tip"
print -l {1..9} 10-mine {11..17} 18P 19 20 > "$TMP/sl1-put"
_ST_RUN --commit --text "SL1 put holding it" --put "f=$TMP/sl1-put"
_ST_EQ "while one holding the other lands" "$RC:$(git show HEAD:f | sed -n '10p;18p' | tr '\n' ' ')" "0:10-mine 18P "

# A stale editor buffer written over the synced checkout
_SL292_REPO sl2
print -l {1..9} 10-mine {11..20} > f
_ST_RUN --commit --text "SL2 whole" -- f
_ST_EQ "a stale file editing one landed line, committed whole, refuses" "$RC:$(git rev-parse HEAD)" "1:$SL_T"
_ST_OUT_HAS "naming the carry" "git edit --carry=${SL_B:0:12}"

# The synced file editing line 10 again, its own line equal to 18's before beside the landed one,
# reads as lacking it as a stale file does – the diff against the tip tells them apart
_SL292_REPO sl4
print -l {1..9} 10-mine {11..17} 18 18P 19 20 > f
_ST_RUN --commit --text "SL4 whole" -- f
_ST_EQ "a synced file holding the other beside a line of its own equal to its before refuses" "$RC:$(git rev-parse HEAD)" "1:$SL_T"
_ST_OUT_HAS "naming that diff and --base for edits on top of what landed" \
	"Your f edits lines that landed and reads as lacking others – where 'git diff ${SL_T:0:12} -- f' shows only your own edits on top of what landed, restoring none of what it replaced, pass --base as above, else merge what landed in as below"
_ST_RUN --commit --text "SL4 whole" --base="${SL_T:0:12}" -- f
_ST_EQ "which lands it" "$RC:$(git show HEAD:f | sed -n '10p;18p;19p' | tr '\n' ' ')" "0:10-mine 18 18P "

# A stale put rewriting a landed line, lacking two braces landed beside two others
# – a diff from what landed lines the braces up elsewhere
_ST_PZ_NEW sl5
print -l x x '}' '}' x '' x > f && git add f && git commit -qm "SL5 base"
print -l Q-line x '}' '}' '}' '}' x '' x > "$TMP/sl5-peer"
GIT_EDIT_ACTOR=sl-peer _ST_RUN --commit --text "SL5 peer" --put "f=$TMP/sl5-peer"
SL_T=$(git rev-parse HEAD)
print -l P-line x '}' '}' x '' x > "$TMP/sl5-put"
_ST_RUN --commit --text "SL5 put" --put "f=$TMP/sl5-put"
_ST_EQ "a stale put lacking repeated lines landed beside copies of them refuses" "$RC:$(git rev-parse HEAD):$(git show HEAD:f | grep -c '}')" "1:$SL_T:4"

# A file the landing's sync left unbrought, both editing line 10
_ST_PZ_NEW sl3
print -l {1..20} > f && git add f && git commit -qm "SL3 base"
SL_B=$(git rev-parse HEAD)
print -l {1..9} 10-mine {11..20} > f
GIT_EDIT_ACTOR=sl-peer _ST_RUN --commit --text "SL3 peer 10+18" --edits '{"f": [["10\n", "10P\n"], ["18\n", "18P\n"]]}'
SL_T=$(git rev-parse HEAD)
_ST_EQ "a landing conflicting with the checkout's line records the file" "$(sed -n 10p f):$(cut -f2 .git/git-edit-unbrought 2>/dev/null)" "10-mine:f"
print -l {1..9} 10-again {11..20} > f
_ST_RUN --commit --text "SL3 whole" -- f
_ST_EQ "its line edited again, the file whole still refuses for the other" "$RC:$(git rev-parse HEAD)" "1:$SL_T"
_ST_OUT_HAS "naming the record's merge" "still sits on ${SL_B:0:7}"
print -l {1..9} 10-again {11..17} 18P 19 20 > f
_ST_RUN --commit --text "SL3 whole holding it" -- f
_ST_EQ "while the file holding the other lands, its own line kept" "$RC:$(git show HEAD:f | sed -n '10p;18p' | tr '\n' ' ')" "0:10-again 18P "
export GIT_EDIT_ACTOR=
unfunction _SL292_REPO
cd "$TMP/repo"
