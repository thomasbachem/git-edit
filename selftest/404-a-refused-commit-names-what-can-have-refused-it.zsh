# A `--commit` git refuses names the cause the tool can tell, never a hook that can't have done it:
# • A failed signature, exit 128, is git's own refusal – a pre-commit hook set up or not
# • Exit 1 with no commit hook set up is git's own too, a hook file that isn't executable being none
# • A hook refusing it is named, the link remedy kept – one defined in config too, where git runs it
_ST_SCENARIO "\e[1;96m[404] a refused commit names what can have refused it\e[0m"
local RF_TIP RF_GIT=$(whence -p git)
_ST_PZ_NEW rf
_ST_PZ_C a.txt a "RF a"
RF_TIP=$(git rev-parse HEAD)
print -r -- b > a.txt
git config commit.gpgSign true && git config gpg.program false
_ST_RUN --commit --text "RF b" -- a.txt
_ST_EQ "a failed signature lands nothing" "$RC:$(git rev-parse HEAD)" "128:$RF_TIP"
_ST_OUT_HAS "named as git's own refusal" "^git-edit: error – The commit was refused (exit 128) – by git itself, as a hook's refusal exits 1, its error above saying why – so nothing landed\$"
_ST_OUT_LACKS "never blaming a hook" 'most often'
_ST_OUT_LACKS "nor offering a link" 'links them for a run'
printf '#!/bin/sh\nexit 0\n' > .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit
_ST_RUN --commit --text "RF b" -- a.txt
_ST_EQ "as it does with a pre-commit hook passing it" "$RC:$(git rev-parse HEAD)" "128:$RF_TIP"
_ST_OUT_HAS "still git's own" "^git-edit: error – The commit was refused (exit 128) – by git itself"
git config --unset commit.gpgSign
# Exit 1 from git itself, through a stand-in no hook runs under
mkdir -p "$TMP/rf-shim"
cat > "$TMP/rf-shim/git" <<RF_SHIM
#!/bin/sh
if [ "\$1 \$2 \$3" = "commit -q --cleanup=whitespace" ]; then echo "error: refused by git" >&2; exit 1; fi
exec "$RF_GIT" "\$@"
RF_SHIM
chmod +x "$TMP/rf-shim/git"
chmod -x .git/hooks/pre-commit
PATH="$TMP/rf-shim:$PATH" _ST_RUN --commit --text "RF b" -- a.txt
_ST_EQ "an exit 1 with no executable hook lands nothing" "$RC:$(git rev-parse HEAD)" "1:$RF_TIP"
_ST_OUT_HAS "named as git's own refusal" "^git-edit: error – The commit was refused (exit 1) – by git itself, as no commit hook is set up, its error above saying why – so nothing landed\$"
printf '#!/bin/sh\nexit 1\n' > .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit
_ST_RUN --commit --text "RF b" -- a.txt
_ST_EQ "a pre-commit hook refusing it lands nothing" "$RC:$(git rev-parse HEAD)" "1:$RF_TIP"
_ST_OUT_HAS "naming the hook, the link remedy kept" "^git-edit: error – The commit was refused (exit 1) – by its pre-commit hook, most likely – so nothing landed – nothing is linked into its worktree"
rm -f .git/hooks/pre-commit
# A hook defined in config, where this git runs those
_ST_PZ_NEW rf-probe
_ST_PZ_C p.txt p "RF probe"
if ! git -c hook.rf.command=false -c hook.rf.event=commit-msg commit -q --allow-empty -m "RF probe 2" 2>/dev/null; then
	cd "$TMP/pz-rf" || return
	git config hook.rf.command false && git config hook.rf.event commit-msg
	_ST_RUN --commit --text "RF b" -- a.txt
	_ST_EQ "a commit-msg hook defined in config refusing it lands nothing" "$RC:$(git rev-parse HEAD)" "1:$RF_TIP"
	_ST_OUT_HAS "naming that hook" "^git-edit: error – The commit was refused (exit 1) – by its commit-msg hook, most likely – so nothing landed"
fi
cd "$TMP/repo"
