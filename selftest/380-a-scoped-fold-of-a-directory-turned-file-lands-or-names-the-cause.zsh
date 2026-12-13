# A scoped fold of a directory turned file – the add sorting before the removals under it – lands
# as the unscoped fold does, and one whose pathspec takes one side only refuses in its own words:
# • Never git's raw directory/file error, nor a false "unmerged entries?" diagnosis
# • A file turned directory, and a `--tree` source, read the same
_ST_SCENARIO "\e[1;96m[380] a scoped fold of a directory turned file lands, or names the side left out\e[0m"
local DF_B
_ST_PZ_NEW df
print -r a > a.txt && git add a.txt && git commit -qm "DF A"
mkdir conf && print -r x > conf/x && print -r y > conf/y && git add conf && git commit -qm "DF B"
git rm -qr conf && print -r flat > conf && git add conf && print -r peer > a.txt && git add a.txt
_ST_RUN --amend-into=HEAD -- conf
_ST_EQ "a scoped fold of a directory turned file lands, the rest left staged" \
	"$RC:$(git show HEAD:conf):$(git ls-tree --name-only HEAD | tr '\n' ' '):$(git diff --cached --name-only)" "0:flat:a.txt conf :a.txt"
_ST_OUT_LACKS "never git's raw error" 'appears as both a file and as a directory'
# A pathspec taking the file but not every removal it replaces
_ST_PZ_NEW df-half
print -r a > a.txt && git add a.txt && git commit -qm "DF A"
mkdir conf && print -r x > conf/x && print -r y > conf/y && git add conf && git commit -qm "DF B"
DF_B=$(git rev-parse HEAD)
git rm -qr conf && print -r flat > conf && git add conf
_ST_RUN --amend-into=HEAD -- conf ':!conf/y'
_ST_EQ "a pathspec taking the file but leaving out a removal under it refuses, nothing landing" "$RC:$(git rev-parse HEAD)" "1:$DF_B"
_ST_OUT_HAS "naming the side left out" 'turns a directory into a file at one path, and the pathspec takes conf but leaves out conf/y'
_ST_OUT_HAS "and both sides to name, without the exclude" 'name both sides, without the exclude: -- conf conf/y'
_ST_OUT_LACKS "never a false unmerged diagnosis" 'unmerged entries'
_ST_OUT_LACKS "nor git's raw error" 'appears as both a file and as a directory'
# The same from a `--tree`
_ST_RUN --amend-into=HEAD --tree="$(git commit-tree "$(git write-tree)" -p HEAD -m composed)" -- conf ':!conf/y'
_ST_OUT_HAS "a --tree's half swap is named the same" 'turns a directory into a file at one path'
# A file turned directory, its removal left out
_ST_PZ_NEW df-file
print -r a > a.txt && git add a.txt && git commit -qm "DF A"
print -r flat > conf && git add conf && git commit -qm "DF B"
DF_B=$(git rev-parse HEAD)
git rm -q conf && mkdir conf && print -r x > conf/x && git add conf
_ST_RUN --amend-into=HEAD -- conf/x
_ST_EQ "a file turned directory whose removal the pathspec leaves out refuses" "$RC:$(git rev-parse HEAD)" "1:$DF_B"
_ST_OUT_HAS "naming it" 'turns a file into a directory at one path, and the pathspec takes conf/x but leaves out conf'
_ST_RUN --amend-into=HEAD -- conf
_ST_EQ "and lands with both sides named" "$RC:$(git show HEAD:conf/x):$(git ls-tree --name-only HEAD | tr '\n' ' ')" "0:x:a.txt conf "
cd "$TMP/repo"
