_gitall_create() {
    local branch=$1
    shift
    local repo rc=0

    for repo in "$@"; do
        printf '\n=== %s ===\n' "$repo"
        git -C "$repo" checkout -b "$branch" || rc=1
    done
    return "$rc"
}
