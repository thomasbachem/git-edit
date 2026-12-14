# A new `-C` worktree beside this checkout is made where another repository's working tree holds
# the checkout untracked, as a home directory kept as a repo does – its next `git add -A` stages
# the checkout as a gitlink already, so one more beside it adds nothing new, as 359 refused:
# • The default path and a sibling one named alike
# • Refused where that repository ignores or tracks the checkout, which its status then shows
#   nothing of, and for a path elsewhere in its working tree
_ST_SCENARIO "\e[1;96m[427] a worktree beside a checkout another repo holds untracked is made\e[0m"
local UW_H UW_T
_ST_PZ_NEW uw-home
UW_H=$PWD
_ST_PZ_C .profile dot "UW dot"
mkdir proj && cd proj && git init -q -b main && git config user.email p@x.invalid && git config user.name P
_ST_PZ_C a.txt a "UW A" && _ST_PZ_C b.txt b "UW B" && _ST_PZ_C c.txt c "UW C" && _ST_PZ_C d.txt d "UW D" && _ST_PZ_C e.txt e "UW E" && _ST_PZ_C f.txt f "UW F"
_ST_EQ "the home repo lists the checkout untracked" "$(git -C "$UW_H" status --porcelain)" "?? proj/"
_ST_RUN --dir -d -y HEAD
_ST_EQ "the default path beside it is made" "${RC}:$(git log --format=%s | tr '\n' '|')" "0:UW E|UW D|UW C|UW B|UW A|"
_ST_CHECK "as a worktree" test -e "$UW_H/proj.git-edit/.git"
git worktree remove --force "$UW_H/proj.git-edit"
_ST_RUN -C "$UW_H/proj-scratch" -d -y HEAD
_ST_EQ "as is a sibling path named" "${RC}:$(git log --format=%s | tr '\n' '|')" "0:UW D|UW C|UW B|UW A|"
git worktree remove --force "$UW_H/proj-scratch"
UW_T=$(git rev-parse HEAD)
_ST_RUN -C "$UW_H/elsewhere/wt" -d -y HEAD
_ST_EQ "a path elsewhere in the home repo refuses" "${RC}:$(git rev-parse HEAD):$([ -e "$UW_H/elsewhere" ] && echo made)" "1:${UW_T}:"
_ST_OUT_HAS "naming its working tree" "path '.*/pz-uw-home/elsewhere/wt' is new and inside the working tree .*/pz-uw-home – "
# The checkout ignored there, its status shows nothing of it – a worktree beside it would show
print -r -- 'proj/' > "$UW_H/.gitignore"
_ST_RUN --dir -d -y HEAD
_ST_EQ "the default path beside a checkout ignored there refuses" "${RC}:$(git rev-parse HEAD):$([ -e "$UW_H/proj.git-edit" ] && echo made)" "1:${UW_T}:"
_ST_OUT_HAS "naming the home repo's working tree" "path '.*/pz-uw-home/proj.git-edit' is new and inside the working tree .*/pz-uw-home – "
print -r -- 'proj*/' > "$UW_H/.gitignore"
_ST_RUN --dir -d -y HEAD
_ST_EQ "one ignored there too is made" "${RC}:$(git log --format=%s | tr '\n' '|')" "0:UW C|UW B|UW A|"
git worktree remove --force "$UW_H/proj.git-edit"
command rm -f "$UW_H/.gitignore"
# Tracked there as a gitlink, a submodule's way without its `.gitmodules`
git -C "$UW_H" add proj 2>/dev/null
UW_T=$(git rev-parse HEAD)
_ST_EQ "the home repo tracks the checkout" "$(git -C "$UW_H" ls-files -s proj | cut -c1-6)" "160000"
_ST_RUN --dir -d -y HEAD
_ST_EQ "the default path beside a checkout tracked there refuses" "${RC}:$(git rev-parse HEAD):$([ -e "$UW_H/proj.git-edit" ] && echo made)" "1:${UW_T}:"
_ST_OUT_HAS "naming the home repo's working tree" "is new and inside the working tree .*/pz-uw-home – "
# A working tree of this repository's own holding a linked one untracked refuses, as before 359
git worktree add -q -b uw-inner inner HEAD
_ST_EQ "the checkout lists its nested worktree untracked" "$(git status --porcelain)" "?? inner/"
cd inner
UW_T=$(git rev-parse HEAD)
_ST_RUN --dir -d -y HEAD
_ST_EQ "the default path beside it in this repo's own working tree refuses" "${RC}:$(git rev-parse HEAD):$([ -e "$UW_H/proj/inner.git-edit" ] && echo made)" "1:${UW_T}:"
_ST_OUT_HAS "naming that working tree" "is new and inside the working tree .*/pz-uw-home/proj – "
cd "$TMP/repo"
