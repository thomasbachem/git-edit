# A --snapshot resume refuses a resolution leaving a path at a mode its merge does not carry,
# which the snapshot would write into the stopped commit and every one sharing its content:
# • Staged or committed at the stop, it refuses with the restore, and restored it lands
# • A fold flipping the mode on purpose sets the merge's mode, so the old one is the stray
# • `--allow-mode-change` on the continue keeps it
_ST_SCENARIO "\e[1;96m[382] a snapshot resume keeps the mode its merge carries\e[0m"
if _ST_MERGE_BASE_OK; then
	local SX_WT SX_T SX_OLD SX_N
	# Makes `pz-sx-<name>`: `run.sh` executable, `SX T` and `SX L` rewriting
	# the line the fold staged at the tip rewrites too, so the fold stops at `SX T`
	_SX_NEW () {
		# Args: <name> [<chmod for the staged fold>]
		_ST_PZ_NEW "sx-$1"
		git config rerere.enabled false
		printf 'a\nb\nc\n' > run.sh && chmod +x run.sh && git add run.sh && git commit -qm "SX base"
		printf 'A\nb\nc\n' > run.sh && git commit -qam "SX T"
		SX_T=$(git rev-parse HEAD)
		printf 'A\nB\nc\n' > run.sh && git commit -qam "SX L"
		SX_OLD=$(git rev-parse HEAD)
		printf 'A\nFIX\nc\n' > run.sh && chmod ${2:-+x} run.sh && git add run.sh
	}
	# Prints each commit's subject and `run.sh` mode, oldest first
	_SX_MODES () {
		local C
		for C in $(git rev-list --reverse HEAD); do printf '%s=%s ' "$(git log -1 --format=%s "$C")" "$(git ls-tree "$C" -- run.sh | cut -c1-6)"; done
	}
	_SX_NEW staged
	_ST_RUN --amend-into="$SX_T" --snapshot -- run.sh
	SX_WT=$(_ST_PZ_WT)
	_ST_EQ "the fold stops at its target" "$RC" "2"
	_ST_REWRITE "${SX_WT:-$ST_NO_WT}" run.sh $'A\nFIX\nc'
	_ST_RUN --continue
	_ST_EQ "a resolution staged without the bit refuses, the branch unmoved" "$RC:$(git rev-parse HEAD)" "2:$SX_OLD"
	_ST_OUT_HAS "naming the path and both modes" 'run\.sh: staged 100644, the merge carries 100755'
	_ST_OUT_HAS "and the restore, worktree and index both" 'chmod -- +x .*run\.sh && git -C .* add --chmod=+x -- run\.sh'
	chmod +x "${SX_WT:-$ST_NO_WT}/run.sh" && git -C "${SX_WT:-$ST_NO_WT}" add -- run.sh
	_ST_RUN --continue
	_ST_EQ "restored, it lands with every commit at the mode it had" "$RC:$(_SX_MODES)" "0:SX base=100755 SX T=100755 SX L=100755 "
	_SX_NEW committed
	_ST_RUN --amend-into="$SX_T" --snapshot -- run.sh
	SX_WT=$(_ST_PZ_WT)
	_ST_REWRITE "${SX_WT:-$ST_NO_WT}" run.sh $'A\nFIX\nc'
	git -C "${SX_WT:-$ST_NO_WT}" commit -qm resolved
	_ST_RUN --continue
	_ST_EQ "one committed at the stop refuses alike" "$RC:$(git rev-parse HEAD)" "2:$SX_OLD"
	_ST_OUT_HAS "named alike" 'run\.sh: staged 100644, the merge carries 100755'
	_ST_RUN --allow-mode-change --continue
	_ST_EQ "--allow-mode-change on the continue keeps it" "$RC:$(_SX_MODES)" "0:SX base=100755 SX T=100644 SX L=100755 "
	_SX_NEW flipped -x
	_ST_RUN --amend-into="$SX_T" --snapshot --allow-mode-change -- run.sh
	SX_WT=$(_ST_PZ_WT)
	_ST_EQ "a fold flipping the bit stops too" "$RC" "2"
	printf 'A\nFIX\nc\n' > "${SX_WT:-$ST_NO_WT}/run.sh" && chmod +x "${SX_WT:-$ST_NO_WT}/run.sh" && git -C "${SX_WT:-$ST_NO_WT}" add -- run.sh
	_ST_RUN --continue
	_ST_EQ "where the commit's old mode is the stray" "$RC:$(git rev-parse HEAD)" "2:$SX_OLD"
	_ST_OUT_HAS "wanting the fold's" 'run\.sh: staged 100755, the merge carries 100644'
	_ST_REWRITE "${SX_WT:-$ST_NO_WT}" run.sh $'A\nFIX\nc'
	_ST_RUN --continue
	_ST_EQ "and the fold's lands through every commit" "$RC:$(_SX_MODES)" "0:SX base=100755 SX T=100644 SX L=100644 "
fi
cd "$TMP/repo"
