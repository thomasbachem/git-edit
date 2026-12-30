# A stop's resolution holding a line of a later commit refuses only where it stands in for that
# commit's own change – where the commit still makes it, the resolution goes on and lands:
# • Its line repeats one the stop's commit always held, put back after an edit took it out
# • It removed a line the stop's commit, now before it, renames or rewords
# • It rewrote a block the stop's commit, now before it, deletes, most of its change elsewhere
# As the landing would refuse them, two refuse there still:
# • A line it puts in, as far off as git prints one hunk, whatever indent the stop's own has
# • A line it removes, which the stop's commit moves to another file with its code
_ST_SCENARIO "\e[1;96m[445] a stop warns only of lines held in their place\e[0m"
local HP_X HP_L HP_WT HP_T HP_WARNS="The staged resolution takes in what a later commit changes"
# Commits <line>... as <file>
_S445_C () {
	# Args: <subject> <file> <line>...
	print -l -- "${@:3}" > "$2" && git add -- "$2" && git commit -qm "$1"
}
# Goes on from the first stop, its files staged by then, resolving any later one to <commit>'s tree
_S445_FINISH () {
	# Args: <commit>...
	local C
	_ST_RUN --continue
	_ST_OUT_LACKS "$HP_WHAT refuses nothing at the stop" "$HP_WARNS"
	for C in "$@"; do
		[ $RC = 2 ] || break
		git -C "${$(_ST_PZ_WT):-$ST_NO_WT}" read-tree -u --reset "$C" 2>/dev/null
		_ST_RUN --continue
	done
	_ST_EQ "and lands, the tip as it was" "$RC:$(git rev-parse 'HEAD^{tree}')" "0:$HP_T"
}
export GIT_EDIT_NO_SELF_RESOLVE=1

local HP_WHAT="a repeated line put back"
_ST_PZ_NEW hp-repeat
git config rerere.enabled false
_S445_C "HP base" f head "one:" '  `name`["x\y"]  what' tail
_S445_C "HP E" f head "one:" '  `name`["x\y"]  what' "two:" '  `name`["x\y"]  what' tail
_S445_C "HP X" f head "one:" '  `name`["x\y"]  what' "two, changed:" '  `name`["x\y"]  what' tail
_S445_C "HP L" f head "zero:" '  `name`["x\y"]  what' "one:" '  `name`["x\y"]  what' "two, changed:" '  `name`["x\y"]  what' tail
HP_T=$(git rev-parse 'HEAD^{tree}')
_ST_RUN HEAD~2
_ST_RESOLVE "${$(_ST_PZ_WT):-$ST_NO_WT}" f "$(print -l head "one:" '  `name`["x\y"]  what' other tail)"
_ST_RUN --continue
_ST_EQ "an edit taking a block out stops the commit changing it" "$RC" "2"
git -C "${$(_ST_PZ_WT):-$ST_NO_WT}" read-tree -u --reset "$(git log -1 --format=%H --grep='^HP X$')" 2>/dev/null
_S445_FINISH HEAD

# L removes a line, X renames a word on the lines around it, then goes before L
HP_WHAT="a line the stop's commit renames"
_ST_PZ_NEW hp-rename
git config rerere.enabled false
_S445_C "HP base" f a "modal.open()" "modal.level = 1" "modal.bar(x)" "modal.show()" b c d
_S445_C "HP L" f a "modal.open()" "modal.show()" b2 c d && HP_L=$(git rev-parse HEAD)
_S445_C "HP X" f a "win.open()" "win.show()" b2 c d && HP_X=$(git rev-parse HEAD)
HP_T=$(git rev-parse 'HEAD^{tree}')
_ST_RUN --move="$HP_X" --before="$HP_L"
_ST_RESOLVE "${$(_ST_PZ_WT):-$ST_NO_WT}" f "$(print -l a "win.open()" "win.level = 1" "win.bar(x)" "win.show()" b c d)"
_S445_FINISH "$HP_X"

# L moves a comment and its code to another file, X rewords the comment there, then goes before L
HP_WHAT="a line the stop's commit rewords"
_ST_PZ_NEW hp-reword
git config rerere.enabled false
_S445_C "HP other" g top
_S445_C "HP base" f a "// Judged by all four" "code()" "more()" b
print -l top "// Judged by all four" "code()" "more()" > g && git add g
_S445_C "HP L" f a b && HP_L=$(git rev-parse HEAD)
_S445_C "HP X" g top "// Judged by these" "code()" "more()" && HP_X=$(git rev-parse HEAD)
HP_T=$(git rev-parse 'HEAD^{tree}')
_ST_RUN --move="$HP_X" --before="$HP_L"
HP_WT=$(_ST_PZ_WT)
_ST_RESOLVE "${HP_WT:-$ST_NO_WT}" g top
_ST_RESOLVE "${HP_WT:-$ST_NO_WT}" f "$(print -l a "// Judged by these" "code()" "more()" b)"
_S445_FINISH "$HP_X"

# L rewrites a line of a block and more besides, X deletes the block, then goes before L
HP_WHAT="a block the stop's commit deletes"
_ST_PZ_NEW hp-deleted
git config rerere.enabled false
_S445_C "HP base" f a "block one" "block two" "block three" b c d e g h
_S445_C "HP L" f a "block one" "block 2" "block three" b c2 d2 e2 g h && HP_L=$(git rev-parse HEAD)
_S445_C "HP X" f a b c2 d2 e2 g h && HP_X=$(git rev-parse HEAD)
HP_T=$(git rev-parse 'HEAD^{tree}')
_ST_RUN --move="$HP_X" --before="$HP_L"
_ST_RESOLVE "${$(_ST_PZ_WT):-$ST_NO_WT}" f "$(print -l a b c d e g h)"
_S445_FINISH "$HP_X"

# Later commits each add a line the resolution holds elsewhere:
# • Three lines off its place, or four
# • Past another line they change, six lines between as git joins hunks, or seven
# One removes the line above the stop's own, and two take a line out and put it back that the stop's
# commit always held, the resolution repeating it further down
HP_WHAT="its place"
_ST_PZ_NEW hp-edges
git config rerere.enabled false
local -a HP_R=("row "{1..90})
_S445_C "HP base" f "gone row" own "${HP_R[@]:0:80}" "again row" "${HP_R[@]:80}"
_S445_C "HP X" f "gone row" owned "${HP_R[@]:0:80}" "again row" "${HP_R[@]:80}" && HP_X=$(git rev-parse HEAD)
_S445_L () {
	# Args: <subject> <awk program>
	LC_ALL=C awk "$2" f > f.new && mv f.new f && git add f && git commit -qm "$1"
}
_S445_L "HP gone" '$0 != "gone row"'
_S445_L "HP 3 down" '1; $0 == "row 10" { print "three down" }'
_S445_L "HP 4 down" '1; $0 == "row 20" { print "four down" }'
_S445_L "HP 3 up" '1; $0 == "row 30" { print "three up" }'
_S445_L "HP 4 up" '1; $0 == "row 40" { print "four up" }'
_S445_L "HP joined" '$0 == "row 57" { $0 = "row 57 by joined" } 1; $0 == "row 50" { print "six between" }'
_S445_L "HP apart" '$0 == "row 73" { $0 = "row 73 by apart" } 1; $0 == "row 65" { print "seven between" }'
_S445_L "HP out" '$0 != "again row"'
_S445_L "HP back" '1; $0 == "row 80" { print "again row" }'
LC_ALL=C awk '$0 == "owned" { $0 = "owned twice" } 1' f > f.new && mv f.new f && git add f
_ST_RUN --amend-into="$HP_X" -- f
HP_WT=$(_ST_PZ_WT)
_ST_RESOLVE "${HP_WT:-$ST_NO_WT}" f "$(print -l "owned twice" "${HP_R[@]:0:80}" "again row" "${HP_R[@]:80}" | LC_ALL=C awk '
	1; $0 == "row 13" { print "three down" } $0 == "row 24" { print "four down" } $0 == "row 27" { print "three up" }
	$0 == "row 36" { print "four up" } $0 == "row 57" { print "six between" } $0 == "row 73" { print "seven between" }
	$0 == "row 88" { print "again row" }')"
_ST_RUN --continue
_ST_EQ "a line counts as far from $HP_WHAT as git prints one hunk, no further" \
	"$(print -r -- "$OUT" | LC_ALL=C sed -n 's/^.* "\(.*\)" held here.*/\1/p')" "$(print -l "gone row" "three down" "three up" "six between")"
_ST_RUN --abort
git restore --staged f && git checkout -q -- f

# Goes on past the stop's refusal to the landing's, resolving a later stop to <commit>'s tree
_S445_REFUSED () {
	# Args: <commit> <what the stop names, a regex> <what the landing names, a regex>
	HP_T=$(git rev-parse HEAD)
	_ST_RUN --continue
	_ST_OUT_HAS "$HP_WHAT refuses at the stop" "$2"
	_ST_RUN --continue
	if [ $RC = 2 ]; then
		git -C "${$(_ST_PZ_WT):-$ST_NO_WT}" read-tree -u --reset "$1" 2>/dev/null
		_ST_RUN --continue
	fi
	_ST_EQ "as at the landing" "$RC:$(git rev-parse HEAD)" "1:$HP_T"
	_ST_OUT_HAS "for that line too" "$3"
	_ST_RUN --abort
}

# X steps in the last branch, L ahead of them all – the fold's stop does as L, six lines up
HP_WHAT="a line taken in at another indent than the stop's own"
_ST_PZ_NEW hp-far
git config rerere.enabled false
local -a HP_RUN=("if pass" "go" "elif hover" "point" "wait")
_S445_C "HP base" f "run {" "}"
_S445_C "HP X" f "run {" "${HP_RUN[@]}" "elif fail" "mode" "else" "  step(n)" "  draw(n)" "}" && HP_X=$(git rev-parse HEAD)
_S445_C "HP L" f "run {" "if fail" "mode" "}" "step(n)" "each {" "${HP_RUN[@]/#/  }" "  else" "    draw(n)" "  }" "}" "}"
print -l "run {" "if slow" "mode" "}" "step(n)" "each {" "${HP_RUN[@]/#/  }" "  else" "    draw(n)" "  }" "}" "}" > f && git add f && HP_L=$(git write-tree)
_ST_RUN --amend-into="$HP_X" -- f
_ST_RESOLVE "${$(_ST_PZ_WT):-$ST_NO_WT}" f "$(print -l "run {" "if slow" "mode" "}" "step(n)" "${HP_RUN[@]}" "else" "draw(n)" "}")"
_S445_REFUSED "$HP_L" 'its line "step(n)" held here' 'its line "step(n)" held at the stop'
git restore --staged f && git checkout -q -- f

# L takes two lines out of a block, X moves the block to another file, then goes before L
HP_WHAT="a line gone with its code to another file"
_ST_PZ_NEW hp-moved
git config rerere.enabled false
_S445_C "HP base" f a "block {" "  one()" "  // Told once" "  told()" "  two()" "}" b c d e
_S445_C "HP L" f a "block {" "  one()" "  two()" "}" b c2 d2 e2 && HP_L=$(git rev-parse HEAD)
print -l "block {" "one()" "two()" "}" > g && git add g
_S445_C "HP X" f a b c2 d2 e2 && HP_X=$(git rev-parse HEAD)
_ST_RUN --move="$HP_X" --before="$HP_L"
HP_WT=$(_ST_PZ_WT)
_ST_RESOLVE "${HP_WT:-$ST_NO_WT}" g "$(print -l "block {" "one()" "// Told once" "told()" "two()" "}")"
_ST_RESOLVE "${HP_WT:-$ST_NO_WT}" f "$(print -l a b c d e)"
_S445_REFUSED "$HP_X" 'its removal of "  // Told once" held here' 'its removal of "  // Told once" held at the stop'
unset GIT_EDIT_NO_SELF_RESOLVE
