_gitall_checkout() {
    local parallel=$1
    shift
    local branch=$1
    shift
    _gitall_run "$parallel" "$@" -- checkout "$branch"
}
