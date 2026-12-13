# The command re-pointing an annotated tag left in a rewritten span keeps its message byte for
# byte, run as printed – a wrapped first paragraph and lines opening on a `#` included – its tagger
# and date taken anew, as its note says
# • A signed one's message comes back without its signature, which the note says to make anew
# • A lightweight one's stays a plain `git tag -f`
_ST_SCENARIO "\e[1;96m[388] an annotated tag's re-point keeps its message byte for byte\e[0m"
local TM_C TM_TO TM_V1 TM_V2 TM_S1 TM_CMD
# Prints tag <name>'s message as its object holds it, past the header, hashed
_TM_MSG () {
	git cat-file tag "refs/tags/$1" | sed '1,/^$/d' | git hash-object --stdin
}
_ST_PZ_NEW tm
git commit -q --allow-empty -m "TM A" && git commit -q --allow-empty -m "TM B"
TM_C=$(git rev-parse HEAD)
printf 'Rel 1.0: parser rewrite\nand faster startup\n\n# Changes\n#42 crash on empty input fixed\nOther notes\n' | git tag -a --cleanup=verbatim -F - v1 HEAD
git tag -a -m "$(printf 'Rel 2.0\nwrapped')" v2 HEAD
printf 'object %s\ntype commit\ntag s1\ntagger P <p@x.invalid> 1112911993 +0000\n\nSigned rel\nwrapped too\n\n#7 fixed\n-----BEGIN PGP SIGNATURE-----\nnot a real one\n-----END PGP SIGNATURE-----\n' "$TM_C" | git mktag > "$TMP/tm-s1"
git update-ref refs/tags/s1 "$(<"$TMP/tm-s1")"
git tag v3 HEAD
TM_V1=$(_TM_MSG v1) TM_V2=$(_TM_MSG v2)
TM_S1=$(printf 'Signed rel\nwrapped too\n\n#7 fixed\n' | git hash-object --stdin)
_ST_RUN -M --text="TM A2" HEAD~1
TM_TO=$(git rev-parse --short=12 HEAD)
_ST_OUT_HAS "an annotated tag's re-point taken verbatim past its header" \
	"^  git cat-file tag refs/tags/v1 | LC_ALL=C sed '1,/^\$/d' | git tag -f -a --cleanup=verbatim -F - v1 $TM_TO\$"
_ST_OUT_HAS "said to keep its message, its tagger and date taken anew" \
	'^An annotated tag – the command keeps its message byte for byte, its tagger and date taken anew$'
_ST_OUT_HAS "a signed one's cut at its signature" \
	"^  git cat-file tag refs/tags/s1 | LC_ALL=C sed '1,/^\$/d;/^-----BEGIN PGP SIGNATURE-----\$/,\$d' | git tag -f -a --cleanup=verbatim -F - s1 $TM_TO\$"
_ST_OUT_HAS "said to drop it" ', its signature dropped: add -s to sign it anew$'
_ST_OUT_HAS "a lightweight one's a plain git tag -f" "^  git tag -f v3 $TM_TO\$"
# Each run as printed, the line under the one naming its tag
for TM_CMD in ${(f)"$(sed -n '/^Tag .* points into the rewritten span/{n;s/^  //p;}' <<<"$OUT")"}; do
	eval "$TM_CMD" >/dev/null 2>&1
done
_ST_EQ "a wrapped first paragraph and # lines kept byte for byte, on the counterpart" \
	"$(git rev-parse 'v1^{commit}'):$(_TM_MSG v1)" "$(git rev-parse HEAD):$TM_V1"
_ST_EQ "as is a default-cleanup tag's message" "$(git rev-parse 'v2^{commit}'):$(_TM_MSG v2)" "$(git rev-parse HEAD):$TM_V2"
_ST_EQ "and a signed one's, without its signature, its tagger date taken anew" \
	"$(git rev-parse 's1^{commit}'):$(_TM_MSG s1):$(git for-each-ref --format='%(contents:signature)' refs/tags/s1):$(git for-each-ref --format='%(taggerdate:unix)' refs/tags/s1 | grep -cx 1112911993)" \
	"$(git rev-parse HEAD):$TM_S1::0"
_ST_EQ "a lightweight one moved as one" "$(git rev-parse v3)" "$(git rev-parse HEAD)"
_ST_EQ "each still annotated, the lightweight one still not" "$(git cat-file -t v1) $(git cat-file -t v2) $(git cat-file -t s1) $(git cat-file -t v3)" "tag tag tag commit"

unfunction _TM_MSG
cd "$TMP/repo"
