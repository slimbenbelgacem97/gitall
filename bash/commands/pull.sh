_gitall_pull() {
    local parallel=$1
    shift
    _gitall_run "$parallel" "$@" -- pull
}
