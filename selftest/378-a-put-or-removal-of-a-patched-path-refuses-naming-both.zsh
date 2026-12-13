# A put or removal of a path a patch changes refuses, naming both – applied after the patch,
# the put would replace its change and the removal drop it – while an edit or a chmod
# onto the patched file still composes, as does a put of another path
_ST_SCENARIO "\e[1;96m[378] a put or removal of a path a patch changes refuses, naming both\e[0m"
local PP_B
_ST_PZ_NEW pp
print -l a1 a2 a3 > a.txt && print -l b1 b2 b3 > b.txt && print -l c1 c2 c3 > c.txt
git add -A && git commit -qm "PP base"
print -l a1 A2 a3 > a.txt && print -l b1 B2 b3 > b.txt && git diff > "$TMP/pp-ab.patch"
print -l c1 C2 c3 > c.txt && git diff -- c.txt > "$TMP/pp-c.patch"
git checkout -q -- .
PP_B=$(git rev-parse HEAD)
print -l a1 a2 A3-put > "$TMP/pp-put"
_ST_RUN --commit --text "PP rm" --patch="$TMP/pp-ab.patch" --rm=a.txt
_ST_EQ "a removal of a path the patch changes refuses, nothing landing" "$RC:$(git rev-parse HEAD)" "1:$PP_B"
_ST_OUT_HAS "naming both inputs" '--rm a.txt: also changed by --patch pp-ab.patch'
_ST_RUN --commit --text "PP put" --patch="$TMP/pp-ab.patch" --put=a.txt="$TMP/pp-put"
_ST_EQ "as does a put of it" "$RC:$(git rev-parse HEAD)" "1:$PP_B"
_ST_OUT_HAS "naming both inputs too" '--put a.txt: also changed by --patch pp-ab.patch'
# Of several patches, the one changing the path is named
_ST_RUN --commit --text "PP second" --patch="$TMP/pp-c.patch" --patch="$TMP/pp-ab.patch" --put=b.txt="$TMP/pp-put"
_ST_OUT_HAS "of several patches, the one changing the path is named" '--put b.txt: also changed by --patch pp-ab.patch'
# A fold composes through the same inputs
_ST_RUN --amend-into=HEAD --patch="$TMP/pp-ab.patch" --rm=a.txt
_ST_EQ "a fold refuses the same" "$RC:$(git rev-parse HEAD)" "1:$PP_B"
_ST_OUT_HAS "in the same words" '--rm a.txt: also changed by --patch pp-ab.patch'
git reset -q --hard "$PP_B"
_ST_RUN --commit --text "PP compose" --patch="$TMP/pp-ab.patch" --put=c.txt="$TMP/pp-put" \
	--edits '{"a.txt": [["A2\n", "A2-edit\n"]]}' --chmod=b.txt=+x
_ST_EQ "an edit and a chmod compose onto the patched files, a put of another path beside them" \
	"$RC:$(git show HEAD:a.txt | tr '\n' ' '):$(git ls-tree HEAD b.txt | cut -c1-6):$(git show HEAD:b.txt | tr '\n' ' '):$(git show HEAD:c.txt | tr '\n' ' ')" \
	"0:a1 A2-edit a3 :100755:b1 B2 b3 :a1 a2 A3-put "
cd "$TMP/repo"
