# Where the caller set no label, the session id an agent gives each command it runs labels the run,
# so parallel sessions stay apart with no setup:
# • Prefixed with the agent's name, the first of the list taking it – Claude Code's ahead of Codex's
# • goose's `AGENT_SESSION_ID` only beside its `AGENT=goose`, as the name is no agent's own
# • A label set wins, and an empty one keeps the run unlabeled
# • Two sessions told apart so, a stale file taken whole refuses to take back the other's landing,
#   while a session's own landing stays its own to take back
_ST_SCENARIO "\e[1;96m[428] an agent's session id labels a run where none is set\e[0m"
local AS_HOME=$HOME AS_REF
# Kept from any startup file filling in a label where none is set
export HOME=$TMP
_ST_PZ_NEW agent-sid
AS_REF=$(git symbolic-ref HEAD)
_ST_PZ_C f.txt "$(printf 'o1\no2\no3\no4\no5\no6\no7\no8')" "AS base"
unset GIT_EDIT_ACTOR
export CLAUDE_CODE_SESSION_ID=sa
_ST_RUN --exec -- git commit -q --allow-empty -m "AS claude"
_ST_EQ "Claude Code's session id labels the run" "$RC:$(git reflog show -1 --format=%gs "$AS_REF")" "0:git edit: exec [claude_sa]"
export CODEX_THREAD_ID=tx
_ST_RUN --exec -- git commit -q --allow-empty -m "AS both"
_ST_EQ "ahead of Codex's" "$RC:$(git reflog show -1 --format=%gs "$AS_REF")" "0:git edit: exec [claude_sa]"
unset CLAUDE_CODE_SESSION_ID
_ST_RUN --exec -- git commit -q --allow-empty -m "AS codex"
_ST_EQ "Codex's thread id labels it alone" "$RC:$(git reflog show -1 --format=%gs "$AS_REF")" "0:git edit: exec [codex_tx]"
unset CODEX_THREAD_ID
export MUSE_SESSION_ID=mu
_ST_RUN --exec -- git commit -q --allow-empty -m "AS muse"
_ST_EQ "and so does the list's last, Muse Code's" "$RC:$(git reflog show -1 --format=%gs "$AS_REF")" "0:git edit: exec [muse_mu]"
unset MUSE_SESSION_ID
export AGENT_SESSION_ID=20261214_3
_ST_RUN --exec -- git commit -q --allow-empty -m "AS generic"
_ST_EQ "a generic session id alone labels nothing" "$RC:$(git reflog show -1 --format=%gs "$AS_REF")" "0:git edit: exec"
export AGENT=goose
_ST_RUN --exec -- git commit -q --allow-empty -m "AS goose"
_ST_EQ "beside goose's marker it does" "$RC:$(git reflog show -1 --format=%gs "$AS_REF")" "0:git edit: exec [goose_20261214_3]"
unset AGENT AGENT_SESSION_ID
export CODEX_THREAD_ID=tx
export GIT_EDIT_ACTOR=mine
_ST_RUN --exec -- git commit -q --allow-empty -m "AS set"
_ST_EQ "a label set wins" "$RC:$(git reflog show -1 --format=%gs "$AS_REF")" "0:git edit: exec [mine]"
export GIT_EDIT_ACTOR=
_ST_RUN --exec -- git commit -q --allow-empty -m "AS empty"
_ST_EQ "an empty one keeps the run unlabeled" "$RC:$(git reflog show -1 --format=%gs "$AS_REF")" "0:git edit: exec"
unset GIT_EDIT_ACTOR CODEX_THREAD_ID
# Two Claude Code sessions in one checkout – the second writing back its stale copy of a file
export CLAUDE_CODE_SESSION_ID=sa
_ST_RUN --exec -- sh -c "printf 'o1\nP1\no3\no4\no5\no6\no7\no8\n' > f.txt && git commit -qam 'AS A lands P1'"
_ST_EQ "one session lands a line, the checkout brought along" "$RC:$(sed -n 2p f.txt)" "0:P1"
printf 'o1\no2\no3\no4\no5\no6\nS7\no8\n' > f.txt
export CLAUDE_CODE_SESSION_ID=sb
_ST_RUN --commit --text "AS B S7" -- f.txt
_ST_EQ "the other's stale file taken whole refuses" "$RC:$(git show HEAD:f.txt | sed -n 2p)" "1:P1"
_ST_OUT_HAS "naming whose landing it would take back" 'would take back what another caller landed: f.txt (claude_sa.s exec run'
export CLAUDE_CODE_SESSION_ID=sa
_ST_RUN --commit --text "AS A S7" -- f.txt
_ST_EQ "while the landing session may take its own back" "$RC:$(git show HEAD:f.txt | sed -n '2p;7p' | tr '\n' ' ')" "0:o2 S7 "
unset CLAUDE_CODE_SESSION_ID
export GIT_EDIT_ACTOR= HOME=$AS_HOME
cd "$TMP/repo"
