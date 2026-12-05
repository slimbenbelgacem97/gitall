_gitall_pull() {
    local repo rc=0
    for repo in "$@"; do
        printf '\n=== %s ===\n' "$repo"
        git -C "$repo" pull || rc=1
    done
    return "$rc"
}
