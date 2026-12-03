# Inputs taking back what landed refuse naming `--base` for edits that change what landed, else
# their rebuild from the tip's copy – never a carry, which changes nothing they read:
# • `--edits` on the synced tip editing a landed line again beside a line equal to its old
# • The same through `--patch`, then `--base` as named lands it
_ST_SCENARIO "\e[1;96m[337] an input's landings refusal names --base, never a carry\e[0m"
local IB_T IB_FORM

for IB_FORM in edits patch; do
	_ST_PZ_NEW ib-$IB_FORM
	print -l {1..20} > f && git add f && git commit -qm "IB base"
	GIT_EDIT_ACTOR=ib-peer _ST_RUN --commit --text "IB peer 10+18" --edits '{"f": [["10\n", "10P\n"], ["18\n", "18P\n"]]}'
	IB_T=$(git rev-parse HEAD)
	case $IB_FORM in
		(edits) GIT_EDIT_ACTOR=ib-self _ST_RUN --commit --text "IB mine" --edits '{"f": [["10P\n", "10-mine\n"], ["18P\n", "18\n18P\n"]]}' ;;
		(patch)
			print -l {1..9} 10-mine {11..17} 18 18P 19 20 > "$TMP/ib-f"
			git diff --no-index -- f "$TMP/ib-f" | sed "s#^+++ .*#+++ b/f#" > "$TMP/ib.patch"
			GIT_EDIT_ACTOR=ib-self _ST_RUN --commit --text "IB mine" --patch="$TMP/ib.patch" ;;
	esac
	_ST_EQ "a change by --$IB_FORM editing a landed line again refuses" "$RC:$(git rev-parse HEAD)" "1:$IB_T"
	_ST_OUT_HAS "naming --base for edits that change what landed, else their rebuild from the tip ($IB_FORM)" \
		"^  Your change takes back what landed on f – where your edits change what landed rather than restore what it replaced, pass --base as above, else build them again from the tip's copy (git show ${IB_T:0:12}:<path>), or leave out the part undoing it, then run this again.$"
	_ST_OUT_LACKS "never a carry ($IB_FORM)" "--carry"
done
GIT_EDIT_ACTOR=ib-self _ST_RUN --commit --text "IB mine" --base="${IB_T:0:12}" --patch="$TMP/ib.patch"
_ST_EQ "and --base, as named, lands it" "$RC:$(git show HEAD:f | sed -n '10p;18p;19p' | tr '\n' ' ')" "0:10-mine 18 18P "
cd "$TMP/repo"
