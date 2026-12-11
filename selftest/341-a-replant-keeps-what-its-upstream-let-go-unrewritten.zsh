# A replant keeps the branch's own commits its upstream's reflog held but let go unrewritten
# – never blamed on a rewrite and left out:
# • A land of the branch taken back by `--undo`, the upstream and the branch moving on after
# • A commit moved off the upstream by a reset, the branch already on top of it
# • Yet a fork a rewrite orphaned is recovered as before, an undone land in the reflog
_ST_SCENARIO "\e[1;96m[341] a replant keeps what its upstream let go unrewritten\e[0m"
local UL_TIP
_ST_PZ_NEW ul-undo
_ST_PZ_C f base "UL base"
git checkout -q -b feature
_ST_PZ_C a a1 "UL F1"
_ST_PZ_C b b1 "UL F2"
git checkout -q main
_ST_RUN --land=feature
_ST_RUN --undo
_ST_PZ_C m m1 "UL M2"
git checkout -q feature
_ST_PZ_C c c1 "UL F3"
_ST_RUN --onto=main
_ST_EQ "a land taken back leaves its commits to the branch, replanted with the rest" \
	"$RC:$(git log --format=%s main..feature | paste -sd'|' -)" "0:UL F3|UL F2|UL F1"
_ST_OUT_LACKS "never blamed on a rewrite" "orphaned by a rewrite"
_ST_PZ_NEW ul-reset
_ST_PZ_C f base "UL base"
_ST_PZ_C a a1 "UL F1"
git branch feature
git reset -q --hard HEAD~1
git checkout -q feature
_ST_PZ_C b b1 "UL F2"
UL_TIP=$(git rev-parse HEAD)
_ST_RUN --onto=main
_ST_EQ "a branch already on top of a reset upstream ends unchanged" "$RC:$(git rev-parse feature)" "0:$UL_TIP"
_ST_OUT_HAS "and says so" '^Already on top of main – nothing to replay\.$'
# With an undone land in the reflog, a fork a fold orphaned is still the reflog's
_ST_PZ_NEW ul-rewrite
_ST_PZ_C f base "UL base"
_ST_PZ_C m m1 "UL M1"
git branch feature
git checkout -q -b other && _ST_PZ_C o o "UL other" && git checkout -q main
_ST_RUN --land=other
_ST_RUN --undo
print -r -- m2 > m && git add m && _ST_RUN --amend-into=HEAD -- m
git checkout -q feature
_ST_PZ_C c c1 "UL F1"
_ST_RUN --onto=main
_ST_EQ "a fork a rewrite orphaned is recovered past an undone land" \
	"$RC:$(git log --format=%s main..feature | paste -sd'|' -)" "0:UL F1"
_ST_OUT_HAS "said so" 'orphaned by a rewrite – recovered from the reflog'
cd "$TMP/repo"
