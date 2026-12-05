_gitall_fetch() {
    local repo rc=0
    for repo in "$@"; do
        printf '\n=== %s ===\n' "$repo"
        git -C "$repo" fetch --all --prune || rc=1
    done
    return "$rc"
}
