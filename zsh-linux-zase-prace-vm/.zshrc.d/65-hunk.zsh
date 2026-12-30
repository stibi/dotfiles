# hunk browser reviews (`--web`, hunk >= 0.26).
#
# Each hw* function starts a review that a browser shows in place of the
# terminal UI, prints its URL and copies it to the laptop's clipboard. The
# review follows edits as they happen and runs until Ctrl+C.
#
#   hw  [-- <path>...]   everything not yet committed: staged, unstaged and
#                        untracked, across the whole repo (`hunk diff HEAD`)
#   hws [-- <path>...]   only what is staged, i.e. the next commit
#   hwu [-- <path>...]   commits made but not pushed (`@{u}..HEAD`)
#   hwb [-- <path>...]   the whole branch: everything since it left the default
#                        branch, committed or not
#   hwc [<rev>]          one commit, HEAD by default: `hwc HEAD~1`, `hwc abc123`
#   hwo <file>           one complete file, not a diff, with notes on any line
#                        (hunk >= 0.27)
#
# Where it is reachable: hunk serves the page from its session daemon on this
# VM's 127.0.0.1:47657 only, and that cannot be changed. The laptop reaches it
# through an SSH forward of the same port (macos/cz.stibi.hunk-tunnel.plist in
# this repo keeps one open), so the printed http://127.0.0.1:47657/... URL
# works there unchanged. Keep the #capability=... part: it is the access key,
# and anyone with the full URL who can reach the port can read the review and
# edit its notes. It stops working when the review ends.
#
# Not `hunk diff` alone for "everything": like `git diff`, it leaves out what
# is staged, so a newly added file shows only its edits since `git add`.
# `hunk diff A B` (two arguments) also fails to resolve on 0.26; use `A..B`.

# Run `hunk <subcommand> ... --web --no-open` and hand out its URL.
#
# --no-open: there is no browser on this VM. The flags go before "$@" so that a
# trailing `-- <path>` from the caller stays a pathspec rather than turning
# --web into one.
#
# hunk writes exactly one line, the URL, to stdout and then never closes it, so
# the read loop lives as long as the review does and Ctrl+C stops both. The
# URL is also sent to the terminal as OSC 52, which Ghostty puts on the
# laptop's clipboard; whether herdr passes OSC 52 through is untested, and if
# it does not, copy the printed URL by hand.
_hunk_web() {
    local sub=$1; shift
    hunk "$sub" --web --no-open "$@" | while IFS= read -r url; do
        print -r -- "$url"
        if { printf '\e]52;c;%s\a' "$(print -rn -- "$url" | base64 -w0)" > /dev/tty } 2>/dev/null; then
            print -u2 "hunk: URL sent to the clipboard. Ctrl+C stops the review."
        else
            print -u2 "hunk: no terminal to copy through; copy the URL above. Ctrl+C stops the review."
        fi
    done
}

# Everything uncommitted. Against HEAD, so staged changes are included too.
hw()  { _hunk_web diff HEAD "$@"; }

# Only the index: what `git commit` would record right now.
hws() { _hunk_web diff --staged "$@"; }

# Commits not yet on the upstream branch, as one combined diff. Needs an
# upstream (`git push -u` once); uncommitted changes are left out.
hwu() { _hunk_web diff '@{u}..HEAD' "$@"; }

# The branch as a reviewer would see it, plus uncommitted work: everything
# since the merge-base with the remote's default branch. Same base as the
# worktrunk `review` alias. Needs origin/HEAD; if it is missing, set it once
# with `git remote set-head origin -a`.
hwb() {
    local base
    base=$(git merge-base HEAD origin/HEAD) || {
        print -u2 "hwb: no merge-base with origin/HEAD (try: git remote set-head origin -a)"
        return 1
    }
    _hunk_web diff "$base" "$@"
}

# A single commit: its message, author and diff. Defaults to HEAD.
hwc() { _hunk_web show "$@"; }

# A whole file rather than a diff, for reading or annotating unchanged code.
hwo() { _hunk_web open "$@"; }
