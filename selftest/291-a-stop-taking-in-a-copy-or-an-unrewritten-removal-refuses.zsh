# A stop's resolution taking in what the moved commit still to come changes refuses, as it does
# for a line of its own text alone:
# • One of two identical rewrites – the copy the rebuilt commit still makes excusing no other
# • The old lines that commit rewrites, which the stop's own commit never touched – no rewrite
#   it makes again, so taken in at the stop and at the landing
# • Each resolved to its own commit's change, the move lands – as a stop rewriting that line
#   itself goes on, whatever text the new order put under it
_ST_SCENARIO "\e[1;96m[291] a stop taking in one of two rewrites or a removal alone refuses\e[0m"
local UB_A UB_B UB_TIP UB_WT

# Commits `f.txt` holding each <line>
_UB_C () {
	# Args: <subject> <line>...
	print -l -- "${@:2}" > f.txt && git add f.txt && git commit -qm "$1"
}
# Builds base, A rewriting it into <A's file> and B into <B's file> – each a line list, `|`-joined
_UB_REPO () {
	# Args: <name> <base> <A's file> <B's file>
	_ST_PZ_NEW "$1"
	git config rerere.enabled false
	_UB_C "UB base" "${(@s:|:)2}"
	_UB_C "UB A" "${(@s:|:)3}" && UB_A=$(git rev-parse HEAD)
	_UB_C "UB B" "${(@s:|:)4}" && UB_B=$(git rev-parse HEAD)
	print x > z.txt && git add z.txt && git commit -qm "UB Z other"
	UB_TIP=$(git rev-parse HEAD)
	_ST_RUN --move="$UB_A" --after="$UB_B"
	UB_WT=$(_ST_PZ_WT)
}
# Resolves B's stop to <file>, goes on past the stop guard where
# it refuses, and resolves each later stop to the tip's content
_UB_FINISH () {
	# Args: <B's file, `|`-joined>
	local -i I
	_ST_RESOLVE "${UB_WT:-$ST_NO_WT}" f.txt "${(F)${(@s:|:)1}}"
	_ST_RUN --continue
	for (( I = 0; I < 3 && RC == 2; I++ )); do
		UB_WT=$(_ST_PZ_WT)
		[ -n "$(git -C "${UB_WT:-$ST_NO_WT}" diff --name-only --diff-filter=U 2>/dev/null)" ] && \
			_ST_RESOLVE "$UB_WT" f.txt "$(git show "$UB_TIP:f.txt")"
		_ST_RUN --continue
	done
}
export GIT_EDIT_NO_SELF_RESOLVE=1

# A rewrites a line held twice, B edits the line under the first copy
local UB_BASE="fn a() {|  return x;|  // a|l05|fn b() {|  return x;|}|l09"
local UB_AF="fn a() {|  return y;|  // a|l05|fn b() {|  return y;|}|l09"
local UB_BF="fn a() {|  return y;|  // a by B|l05|fn b() {|  return y;|}|l09"
_UB_REPO ub1 "$UB_BASE" "$UB_AF" "$UB_BF"
_ST_EQ "moved past an edit beside its line, B's step stops" "$RC" "2"
_UB_FINISH "fn a() {|  return y;|  // a by B|l05|fn b() {|  return x;|}|l09"
_ST_EQ "B's stop taking in one of A's two identical rewrites refuses, the branch unmoved" "$RC:$(git rev-parse HEAD)" "1:$UB_TIP"
_ST_OUT_HAS "naming A and the line held at B's stop" "held at the stop for ${UB_B:0:7}"
_ST_RUN --abort
_UB_REPO ub2 "$UB_BASE" "$UB_AF" "$UB_BF"
_UB_FINISH "fn a() {|  return x;|  // a by B|l05|fn b() {|  return x;|}|l09"
_ST_EQ "resolved to B's change alone, it lands" "$RC:$(git log --format=%s | tr '\n' '|')" "0:UB Z other|UB A|UB B|UB base|"
_ST_EQ "B keeping its own edit alone" "$(git show --format= HEAD~2 -- f.txt | grep -c '^[-+] ')" "2"

# A rewrites calc's body, B edits the brace after it
UB_BASE="fn calc() {|  let a = legacy(1);|  return a;|}|fn next() {}|l06"
UB_AF="fn calc() {|  const v = fresh(1);|  log(v);|  check(v);|  return v;|}|fn next() {}|l06"
UB_BF="fn calc() {|  const v = fresh(1);|  log(v);|  check(v);|  return v;|} // calc|fn next() {}|l06"
_UB_REPO ub3 "$UB_BASE" "$UB_AF" "$UB_BF"
_ST_RESOLVE "${UB_WT:-$ST_NO_WT}" f.txt $'fn calc() {\n} // calc\nfn next() {}\nl06'
_ST_RUN --continue
_ST_EQ "B's stop dropping the old body A rewrites refuses there" "$RC" "2"
_ST_OUT_HAS "naming A's removal held there" "its removal of \"  let a = legacy(1);\" held here"
_UB_FINISH "fn calc() {|} // calc|fn next() {}|l06"
_ST_EQ "gone on, the landing refuses, the branch unmoved" "$RC:$(git rev-parse HEAD)" "1:$UB_TIP"
_ST_OUT_HAS "naming A's removal held at B's stop" "its removal of \"  let a = legacy(1);\" held at the stop for ${UB_B:0:7}"
_ST_RUN --abort
_UB_REPO ub4 "$UB_BASE" "$UB_AF" "$UB_BF"
_UB_FINISH "fn calc() {|  let a = legacy(1);|  return a;|} // calc|fn next() {}|l06"
_ST_EQ "resolved to B's change alone, that one lands too" "$RC:$(git show --format= HEAD~2 -- f.txt | grep '^[-+][^-+]' | tr '\n' ' ')" "0:-} +} // calc "

# Each commit rewrites the one line whole, D's stop resolved to what D holds
_ST_PZ_NEW ub5
git config rerere.enabled false
_UB_C "UB5 base" 1 && _UB_C "UB5 B" B && UB_B=$(git rev-parse HEAD)
_UB_C "UB5 C" C && UB_A=$(git rev-parse HEAD)
_UB_C "UB5 D" D
_ST_RUN --reorder "$(git rev-parse HEAD)" "$UB_A" "$UB_B"
_ST_RESOLVE "${$(_ST_PZ_WT):-$ST_NO_WT}" f.txt D
_ST_RUN --continue
_ST_OUT_LACKS "a stop rewriting the line itself takes nothing in" 'The staged resolution takes in'
_ST_RUN --abort
unset GIT_EDIT_NO_SELF_RESOLVE
unfunction _UB_C _UB_REPO _UB_FINISH
cd "$TMP/repo"
