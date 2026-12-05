_gitall_list() {
    local repo status changes branch_name

    printf '\nRepositories in %s (%d shown):\n' "${PWD##*/}" "$#"
    printf '%-24s %-24s %s\n' "Repository" "Branch" "Status"
    printf '%-24s %-24s %s\n' "------------------------" "------------------------" "------"
    for repo in "$@"; do
        branch_name=$(git -C "$repo" rev-parse --abbrev-ref HEAD 2>/dev/null || printf 'unknown')
        changes=$(git -C "$repo" status --porcelain 2>/dev/null)
        if [ -n "$changes" ]; then
            status="Modified ($(printf '%s\n' "$changes" | wc -l | tr -d ' '))"
        else
            status='Clean'
        fi
        printf '%-24s %-24s %s\n' "$repo" "$branch_name" "$status"
    done
}
