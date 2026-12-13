# A --snapshot resolution serves every later commit carrying the same content at the same mode:
# • A commit only changing the mode stops once more, pre-filled by rerere, keeping its mode change
# • Content shared at one mode throughout stops once
# • A pause from before the mode was keyed, recording the content alone, still takes its resolution
_ST_SCENARIO "\e[1;96m[391] a snapshot resolution serves only commits at its mode\e[0m"
if _ST_MERGE_BASE_OK; then
	local SM_WT SM_T SM_GD
	# Prints each commit's subject, `run.sh` mode and content, oldest first
	_SM_LOG () {
		local C
		for C in $(git rev-list --reverse HEAD); do
			printf '%s=%s:%s ' "$(git log -1 --format=%s "$C")" "$(git ls-tree "$C" -- run.sh | cut -c1-6)" "$(git show "${C}:run.sh" | tr '\n' ,)"
		done
	}
	# Makes `pz-sm-<name>`: `run.sh` executable, `SM T` rewriting the line the fold staged at the tip
	# rewrites, then <command> run and committed as `SM U`, then `SM V` rewriting that line again
	_SM_NEW () {
		# Args: <name> <command>
		_ST_PZ_NEW "sm-$1"
		printf 'a\nb\nc\n' > run.sh && chmod +x run.sh && git add run.sh && git commit -qm "SM base"
		printf 'A\nb\nc\n' > run.sh && git commit -qam "SM T"
		SM_T=$(git rev-parse HEAD)
		eval "$2" && git add -A && git commit -qm "SM U"
		printf 'A\nB\nc\n' > run.sh && git commit -qam "SM V"
		printf 'A\nFIX\nc\n' > run.sh && git add run.sh
	}
	_SM_NEW chmod 'chmod -x run.sh'
	_ST_RUN --amend-into="$SM_T" --snapshot -- run.sh
	SM_WT=$(_ST_PZ_WT)
	_ST_OUT_HAS "the fold stops at its target" 'at: [0-9a-f]* SM T'
	_ST_RESOLVE "${SM_WT:-$ST_NO_WT}" run.sh $'A\nFIX\nc'
	_ST_RUN --continue
	_ST_EQ "the commit only changing the mode stops once more" "$RC" "2"
	_ST_OUT_HAS "at that commit" 'at: [0-9a-f]* SM U'
	_ST_EQ "pre-filled by rerere at its own mode" \
		"$(tr '\n' , < "${SM_WT:-$ST_NO_WT}/run.sh"):$([ -x "${SM_WT:-$ST_NO_WT}/run.sh" ] && echo 100755 || echo 100644)" \
		"A,FIX,c,:100644"
	git -C "${SM_WT:-$ST_NO_WT}" add run.sh
	_ST_RUN --continue
	_ST_EQ "and it lands, each commit at the mode it had" "$RC:$(_SM_LOG)" \
		"0:SM base=100755:a,b,c, SM T=100755:A,FIX,c, SM U=100644:A,FIX,c, SM V=100644:A,FIX,c, "
	_ST_EQ "the mode change left where it was made" "$(git diff --summary HEAD~2 HEAD~1)" " mode change 100755 => 100644 run.sh"
	_SM_NEW same 'echo u > u.txt'
	_ST_RUN --amend-into="$SM_T" --snapshot -- run.sh
	SM_WT=$(_ST_PZ_WT)
	_ST_RESOLVE "${SM_WT:-$ST_NO_WT}" run.sh $'A\nFIX\nc'
	_ST_RUN --continue
	_ST_EQ "content shared at one mode stops once" "$RC:$(_SM_LOG)" \
		"0:SM base=100755:a,b,c, SM T=100755:A,FIX,c, SM U=100755:A,FIX,c, SM V=100755:A,FIX,c, "
	_SM_NEW legacy 'echo u > u.txt'
	_ST_RUN --amend-into="$SM_T" --snapshot -- run.sh
	SM_WT=$(_ST_PZ_WT)
	SM_GD=$(git -C "${SM_WT:-$ST_NO_WT}" rev-parse --absolute-git-dir 2>/dev/null)
	LC_ALL=C sed 's/	[0-7]* /	/' "${SM_GD:-$ST_NO_WT}/git-edit-snapshot-pending" > "$TMP/sm-pending" && \
		cat "$TMP/sm-pending" > "${SM_GD:-$ST_NO_WT}/git-edit-snapshot-pending"
	_ST_RESOLVE "${SM_WT:-$ST_NO_WT}" run.sh $'A\nFIX\nc'
	_ST_RUN --continue
	_ST_EQ "a pause recording the content alone still takes its resolution" "$RC:$(git show HEAD~1:run.sh | tr '\n' ,)" "0:A,FIX,c,"
fi
cd "$TMP/repo"
