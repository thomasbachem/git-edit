# A stale file editing one of a landing's lines takes back none of its others:
# • A put and a whole file refuse, naming their remedies – one holding the others lands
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
_ST_OUT_HAS "and the rebuild from the tip" 'What you put predates what landed'
print -l {1..9} 10-mine {11..17} 18P 19 20 > "$TMP/sl1-put"
_ST_RUN --commit --text "SL1 put holding it" --put "f=$TMP/sl1-put"
_ST_EQ "while one holding the other lands" "$RC:$(git show HEAD:f | sed -n '10p;18p' | tr '\n' ' ')" "0:10-mine 18P "

# A stale editor buffer written over the synced checkout
_SL292_REPO sl2
print -l {1..9} 10-mine {11..20} > f
_ST_RUN --commit --text "SL2 whole" -- f
_ST_EQ "a stale file editing one landed line, committed whole, refuses" "$RC:$(git rev-parse HEAD)" "1:$SL_T"
_ST_OUT_HAS "naming the carry" "git edit --carry=${SL_B:0:12}"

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
