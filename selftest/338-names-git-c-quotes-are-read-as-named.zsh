# Names git's line output C-quotes – a double quote, a backslash, a tab – are read raw:
# • An edit's removed line a later commit's clean replay put back is named, its fold as worded lands
# • One a resolution kept names none
# • A fold taking back a later commit's whole change names its drop
# • A staged fold dissolving prints commands that land as printed
_ST_SCENARIO "\e[1;96m[338] names git C-quotes are read as named\e[0m"
local CQ_P CQ_T CQ_WT CQ_L CQ_CMD CQ_N=0
local CQ_FN="git () { if [ \"\$1\" = edit ]; then shift; GIT_EDIT_NO_AUTO_OPEN=1 ${(qq)SELF} \"\$@\"; else command git \"\$@\"; fi; }"

for CQ_P in 'd/q"x.js' 'd/a\b.js' $'d/t\tx.js'; do
	_ST_PZ_NEW cq-pb-$(( ++CQ_N ))
	mkdir d
	print -l a b c d e f > "$CQ_P" && git add -A && git commit -qm "CQ base"
	print -l X a b c d e f K > "$CQ_P" && git commit -qam "CQ target adds X K"
	CQ_T=$(git rev-parse HEAD)
	print -l a b c X d e F K > "$CQ_P" && git commit -qam "CQ moves X, edits f"
	print g > g && git add g && git commit -qm "CQ other"
	_ST_RUN "$CQ_T"
	CQ_WT=$(_ST_PZ_WT)
	print -l a b c d e f K > "${CQ_WT:-$ST_NO_WT}/$CQ_P"
	git -C "${CQ_WT:-$ST_NO_WT}" add -- "$CQ_P"
	_ST_RUN --continue
	CQ_L=$(git rev-parse HEAD~1)
	_ST_OUT_HAS "an edit's removed line a later replay put back is named (${(q+)CQ_P})" \
		"^git-edit: ok – refs/heads/main moved .* – d/.*:4 put back by ${CQ_L:0:7} (CQ moves X, edits f)$"
	_ST_OUT_HAS "and the fold of its removal into that commit (${(q+)CQ_P})" \
		"fold it into that commit with --amend-into=${CQ_L:0:7} and --edits taking those lines out of '"
done
# The JSON spelling of the last name, a tab escaped
_ST_RUN --amend-into="$CQ_L" --edits '{"d/t\tx.js": [["c\nX\n", "c\n"]]}'
_ST_EQ "which, followed as worded, lands" "$RC:$(git show "HEAD:$CQ_P" | tr '\n' ' '):$(git show --format= HEAD~1 | grep -c '^+X')" \
	"0:a b c d e F K :0"

# A replay whose resolution kept the removed line names none
_ST_PZ_NEW cq-kept
print -l x y z > 'q"f.txt' && git add -A && git commit -qm "CQ target"
CQ_T=$(git rev-parse HEAD)
print -l x1 y z > 'q"f.txt' && git commit -qam "CQ rewrites x"
print g > g && git add g && git commit -qm "CQ other"
_ST_RUN "$CQ_T"
CQ_WT=$(_ST_PZ_WT)
print -l y z > "${CQ_WT:-$ST_NO_WT}/q\"f.txt" && git -C "${CQ_WT:-$ST_NO_WT}" add 'q"f.txt'
_ST_RUN --continue
_ST_RESOLVE "${CQ_WT:-$ST_NO_WT}" 'q"f.txt' "$(print -l x y z)"
_ST_RUN --continue
_ST_EQ "an edit whose removed line a resolution kept lands" "$RC:$(git show 'HEAD:q"f.txt' | tr '\n' ' ')" "0:x y z "
_ST_OUT_LACKS "naming nothing put back" 'put back by'

# A fold taking back the whole of a later commit's change
_ST_PZ_NEW cq-drop
print -l a b c d e f > 'q"f' && git add -A && git commit -qm "CQ base"
print -l a b c d e f X > 'q"f' && git commit -qam "CQ target adds X"
CQ_T=$(git rev-parse HEAD)
print -l a bL c d e f X > 'q"f' && git commit -qam "CQ later rewrites b"
CQ_L=$(git rev-parse HEAD)
print g > g && git add g && git commit -qm "CQ other"
print -l a b c d e f X Y > 'q"f'
_ST_RUN --amend-into="$CQ_T" --whole -- 'q"f'
_ST_EQ "a fold taking back a later commit's whole change refuses" "$RC:$(git log -1 --format=%s)" "1:CQ other"
_ST_OUT_HAS "naming that commit's drop" "^  That part takes back the whole of ${CQ_L:0:7} (CQ later rewrites b), so a fold into it would leave it empty – drop it instead, 'git edit -d ${CQ_L:0:7}'"

# A staged fold dissolving – its fold into that commit and at the tip, as printed
for CQ_P in 'q"x.js' 'a\b.js'; do
	for CQ_L in "Fold that part into .* instead – " "Or commit that part at the tip ("; do
		_ST_PZ_NEW cq-st-$(( ++CQ_N ))
		print -l "import b from 'b';" "import c from 'c';" "import a from 'a';" "" "main();" > "$CQ_P" && git add -A && git commit -qm "CQ add main"
		CQ_T=$(git rev-parse HEAD)
		print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "main();" > "$CQ_P" && git commit -qam "CQ sort imports"
		print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "main();" "export x;" > "$CQ_P" && git commit -qam "CQ export"
		print -l "import b from 'b';" "import c from 'c';" "" "main();" "export x;" > "$CQ_P" && git add -- "$CQ_P"
		_ST_RUN --amend-into="$CQ_T" -- "$CQ_P"
		_ST_OUT_HAS "a staged fold dissolving refuses as dissolved (${(q+)CQ_P})" "^git-edit: error – The fold dissolved against a later commit's content"
		CQ_CMD=$(print -r -- "$OUT" | sed -n "s/^  $CQ_L'\(.*\)'.*/\1/p" | head -1)
		CQ_CMD=${${CQ_CMD%%\' – only its lines*}%%\'), or, where*}
		OUT=$(sh -c "$CQ_FN; ${CQ_CMD//<msg>/CQ\ at\ tip}" </dev/null 2>&1)
		RC=$?
		_ST_EQ "and lands as printed (${(q+)CQ_P}, ${CQ_L%% *})" \
			"$RC:$(git show "HEAD:$CQ_P" | grep -c "import a"):$(git status --porcelain)" "0:0:"
	done
done
cd "$TMP/repo"
