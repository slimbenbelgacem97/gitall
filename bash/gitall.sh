#!/usr/bin/env bash

_gitall_repositories() {
    local dir base
    for dir in */.git; do
        [ -d "$dir" ] || continue
        base=${dir%/.git}
        printf '%s\n' "$base"
    done
}

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
COMMANDS_DIR="$SCRIPT_DIR/commands"
[ -d "$COMMANDS_DIR" ] || COMMANDS_DIR="${HOME}/.local/share/gitall/commands"
for command_file in "$COMMANDS_DIR"/*.sh; do
    [ -f "$command_file" ] && . "$command_file"
done

_gitall_select() {
    local prompt input index count i
    count=0
    local choices=""

    if command -v fzf >/dev/null 2>&1; then
        printf '%s\n' "$@" | fzf --multi --prompt='Select repos (TAB to mark, ENTER to run) > '
        return
    fi

    printf '\nAvailable repositories:\n'
    i=1
    for repo in "$@"; do
        printf '  [%d] %s\n' "$i" "$repo"
        i=$((i + 1))
    done
    printf '\nEnter repo numbers separated by commas (e.g. 1,3): '
    read -r input
    old_ifs=$IFS
    IFS=','
    for index in $input; do
        index=$(printf '%s' "$index" | tr -d ' ')
        if [ "$index" -ge 1 ] 2>/dev/null && [ "$index" -le "$#" ] 2>/dev/null; then
            i=1
            for repo in "$@"; do
                if [ "$i" -eq "$index" ]; then
                    printf '%s\n' "$repo"
                    break
                fi
                i=$((i + 1))
            done
        fi
    done
    IFS=$old_ifs
}

gitall() {
    local action=${1:-help}
    local branch=""
    local select=false
    local arg repo
    shift || true

    case "$action" in
        -h|--help|help) _gitall_help "${1:-}"; return 0 ;; 
    esac

    action=$(printf '%s' "$action" | tr '[:upper:]' '[:lower:]')
    case "$action" in
        list|ls|pull|fetch|checkout|create|help) ;;
        *) printf "Error: Unknown command '%s'. Run 'gitall --help' to see available commands.\n" "$action" >&2; return 2 ;;
    esac

    local remaining=""
    local -a repos=()
    local -a direct=()

    if [ "$action" = checkout ] || [ "$action" = create ]; then
        branch=${1:-}
        if [ -n "$branch" ]; then
            shift
        fi
    fi

    while [ "$#" -gt 0 ]; do
        arg=$1
        shift
        case "$arg" in
            -s|--select) select=true ;;
            -h|--help|help) _gitall_help "$action"; return 0 ;;
            *) direct+=("$arg") ;;
        esac
    done

    if [ "$action" = checkout ] || [ "$action" = create ]; then
        if [ -z "$branch" ] || [ "$branch" = -h ] || [ "$branch" = --help ] || [ "$branch" = help ]; then
            _gitall_help "$action"
            [ -n "$branch" ] && [ "$branch" != -h ] && [ "$branch" != --help ] && [ "$branch" != help ] && return 2
            return 0
        fi
    fi

    local repo_path
    while IFS= read -r repo_path; do
        [ -n "$repo_path" ] && repos+=("$repo_path")
    done <<EOF
$(_gitall_repositories)
EOF

    if [ "${#repos[@]}" -eq 0 ]; then
        printf 'No Git repositories found in the current directory.\n'
        return 1
    fi

    if [ "${#direct[@]}" -gt 0 ]; then
        local -a filtered=()
        for repo in "${repos[@]}"; do
            for arg in "${direct[@]}"; do
                if [ "$repo" = "$arg" ]; then filtered+=("$repo"); fi
            done
        done
        repos=("${filtered[@]}")
    fi

    if [ "$select" = true ]; then
        local chosen
        chosen=$(_gitall_select "${repos[@]}")
        repos=()
        while IFS= read -r repo; do
            [ -n "$repo" ] && repos+=("$repo")
        done <<EOF
$chosen
EOF
    fi

    if [ "${#repos[@]}" -eq 0 ]; then
        printf 'No repositories selected.\n'
        return 1
    fi

    local rc=0
    case "$action" in
        list|ls)
            _gitall_list "${repos[@]}"
            ;;
        pull)
            _gitall_pull "${repos[@]}"
            rc=$?
            ;;
        fetch)
            _gitall_fetch "${repos[@]}"
            rc=$?
            ;;
        checkout)
            _gitall_checkout "$branch" "${repos[@]}"
            rc=$?
            ;;
        create)
            _gitall_create "$branch" "${repos[@]}"
            rc=$?
            ;;
    esac
    return "$rc"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    gitall "$@"
fi
