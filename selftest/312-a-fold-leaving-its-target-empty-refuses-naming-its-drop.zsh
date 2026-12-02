# A fold taking back its target's whole change refuses up front, nothing applied, naming
# the drop that does the same – never the pause with nothing to resolve git leaves –
# and one dissolving against another session's landing that only adds names both ways on
_ST_SCENARIO "\e[1;96m[312] a fold leaving its target empty refuses, naming its drop\e[0m"
local ET_T ET_TIP

for ET_AT in mid tip; do
	_ST_PZ_NEW et-$ET_AT
	print -l a b > f && git add f && git commit -qm "ET base"
	print -l a b c > f && git commit -qam "ET adds c"
	ET_T=$(git rev-parse HEAD)
	[ $ET_AT = mid ] && print g > g && git add g && git commit -qm "ET other"
	ET_TIP=$(git rev-parse HEAD)
	print -l a b > f && git add f
	_ST_RUN --amend-into="$ET_T" -- f
	_ST_EQ "a fold emptying its target, at the $ET_AT, refuses up front, branch and staging untouched, no pause" \
		"$RC:$(git rev-parse HEAD):$(git diff --cached --name-only):$(_ST_PZ_WT)" "1:${ET_TIP}:f:"
	_ST_OUT_HAS "naming the target and its drop" \
		"^The fold would leave ${ET_T:0:7} (ET adds c) empty, taking back its whole change – nothing was applied$"
	_ST_OUT_HAS "its trailer naming the drop" "^git-edit: error – .* – drop it instead: git edit -d ${ET_T:0:7}$"
	_ST_OUT_LACKS "never a pause with nothing to resolve" 'No conflicted files'
done
git restore --staged f
_ST_RUN -d "$ET_T"
_ST_EQ "and the drop, as printed, lands" "$RC:$(git show HEAD:f | tr '\n' ' ')" "0:a b "

# Where nothing tells a stale copy from a removal meant – a file put from outside
# the checkout lacking a line another session's landing added – both are named
_ST_PZ_NEW et-add
print -l a b c > f && git add f && git commit -qm "ET base"
GIT_EDIT_ACTOR=et-b _ST_RUN --commit --text "ET B own" --edits '{"f": [["a\n", "A\n"]]}'
ET_T=$(git rev-parse HEAD)
GIT_EDIT_ACTOR=et-a _ST_RUN --commit --text "ET A adds d" --edits '{"f": [["c\n", "c\nd\n"]]}'
ET_TIP=$(git rev-parse HEAD)
print -l a2 b c > "$TMP/et-put"
GIT_EDIT_ACTOR=et-b _ST_RUN --amend-into="$ET_T" --put f="$TMP/et-put"
_ST_EQ "a fold dissolving against a landing that only adds refuses" "$RC:$(git rev-parse HEAD)" "1:${ET_TIP}"
_ST_OUT_HAS "naming the copy's update first" \
	"^  Your copy of f predates ${ET_TIP:0:7} (ET A adds d), another session's landing – bring it up to date"
_ST_OUT_HAS "then the commit under --base, where the removal is meant" \
	"^  ${ET_TIP:0:7} (ET A adds d) is another session's landing, so taking its lines back is yours to mean – commit that part at the tip – the fold again as --commit --base=${ET_TIP:0:7} --text <msg> in place of --amend-into, its inputs cut to f – only its lines"
_ST_EQ "in that order" "$(print -r -- "$OUT" | grep -e '^  Your copy of f' -e "^  ${ET_TIP:0:7} (ET A" | cut -c3-6)" "$(print -l "Your" "${ET_TIP:0:4}")"
git restore --staged f && git checkout -q -- f
cd "$TMP/repo"
