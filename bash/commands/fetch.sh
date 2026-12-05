_gitall_fetch() {
    local parallel=$1
    shift
    _gitall_run "$parallel" "$@" -- fetch --all --prune
}
