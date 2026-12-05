#!/usr/bin/env bash

_gitall_repositories() {
    local dir base
    for dir in */.git; do
        [ -d "$dir" ] || continue
        base=${dir%/.git}
        printf '%s\n' "$base"
    done
}

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
COMMANDS_DIR="$SCRIPT_DIR/commands"
[ -d "$COMMANDS_DIR" ] || COMMANDS_DIR="${HOME}/.local/share/gitall/commands"
for command_file in "$COMMANDS_DIR"/*.sh; do
    # shellcheck disable=SC1090
    [ -f "$command_file" ] && . "$command_file"
done

_gitall_select() {
    local input index i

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
    local parallel_override=""
    local parallel=false
    local arg repo
    shift || true

    while [ "$action" = -p ] || [ "$action" = --parallel ] || [ "$action" = --seq ] || [ "$action" = --sequential ]; do
        local requested_parallel
        case "$action" in
            -p|--parallel) requested_parallel=true ;;
            --seq|--sequential) requested_parallel=false ;;
        esac
        if [ -n "$parallel_override" ] && [ "$parallel_override" != "$requested_parallel" ]; then
            printf 'Error: --parallel and --sequential cannot be used together.\n' >&2
            return 2
        fi
        parallel_override=$requested_parallel
        action=${1:-help}
        shift || true
    done

    case "$action" in
        -h|--help|help) _gitall_help "${1:-}"; return 0 ;; 
    esac

    action=$(printf '%s' "$action" | tr '[:upper:]' '[:lower:]')
    case "$action" in
        list|ls|pull|fetch|checkout|create|config|help) ;;
        *) printf "Error: Unknown command '%s'. Run 'gitall --help' to see available commands.\n" "$action" >&2; return 2 ;;
    esac

    if [ "$action" = config ]; then
        _gitall_config "$@"
        return $?
    fi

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
            -p|--parallel)
                if [ "$parallel_override" = false ]; then
                    printf 'Error: --parallel and --sequential cannot be used together.\n' >&2
                    return 2
                fi
                parallel_override=true
                ;;
            --seq|--sequential)
                if [ "$parallel_override" = true ]; then
                    printf 'Error: --parallel and --sequential cannot be used together.\n' >&2
                    return 2
                fi
                parallel_override=false
                ;;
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

    if [ -n "$parallel_override" ]; then
        parallel=$parallel_override
    else
        parallel=$(_gitall_parallel_default) || return $?
    fi

    local rc=0
    case "$action" in
        list|ls)
            _gitall_list "${repos[@]}"
            ;;
        pull)
            _gitall_pull "$parallel" "${repos[@]}"
            rc=$?
            ;;
        fetch)
            _gitall_fetch "$parallel" "${repos[@]}"
            rc=$?
            ;;
        checkout)
            _gitall_checkout "$parallel" "$branch" "${repos[@]}"
            rc=$?
            ;;
        create)
            _gitall_create "$parallel" "$branch" "${repos[@]}"
            rc=$?
            ;;
    esac
    return "$rc"
}

_gitall_parallel_default() {
    local config_file="${HOME}/.gitallconfig"
    local line value=false

    [ -f "$config_file" ] || { printf 'false\n'; return 0; }
    while IFS= read -r line || [ -n "$line" ]; do
        line=${line%$'\r'}
        case "$line" in
            parallel=true) value=true ;;
            parallel=false) value=false ;;
            parallel=*)
                printf "Error: Invalid parallel setting in '%s'. Use true or false.\n" "$config_file" >&2
                return 2
                ;;
        esac
    done < "$config_file"
    printf '%s\n' "$value"
}

_gitall_config() {
    local config_file="${HOME}/.gitallconfig"
    local value

    if [ "$#" -eq 0 ]; then
        value=$(_gitall_parallel_default) || return $?
        printf 'parallel=%s\n' "$value"
        return 0
    fi

    if [ "$#" -ne 2 ] || [ "$1" != parallel ]; then
        printf 'Usage: gitall config [parallel true|false]\n' >&2
        return 2
    fi
    case "$2" in
        true|false) value=$2 ;;
        *)
            printf "Error: parallel must be 'true' or 'false'.\n" >&2
            return 2
            ;;
    esac

    mkdir -p "$(dirname "$config_file")" || return 1
    local temp_file
    temp_file=$(mktemp "${config_file}.XXXXXX") || return 1
    if [ -f "$config_file" ]; then
        awk -F= '$1 != "parallel" { print }' "$config_file" > "$temp_file" || {
            rm -f "$temp_file"
            return 1
        }
    fi
    printf 'parallel=%s\n' "$value" >> "$temp_file" || {
        rm -f "$temp_file"
        return 1
    }
    mv "$temp_file" "$config_file" || {
        rm -f "$temp_file"
        return 1
    }
    printf 'Set parallel=%s in %s\n' "$value" "$config_file"
}

_gitall_run() {
    local parallel=$1
    shift
    local -a repos=()
    local -a git_args=()
    local repo index rc elapsed completed pending failed=false

    while [ "$#" -gt 0 ] && [ "$1" != -- ]; do
        repos+=("$1")
        shift
    done
    [ "$#" -gt 0 ] && shift
    git_args=("$@")
    printf 'Running in %s mode across %d repositories...\n' "$( [ "$parallel" = true ] && printf 'PARALLEL' || printf 'SEQUENTIAL' )" "${#repos[@]}"

    local temp_dir
    temp_dir=$(mktemp -d "${TMPDIR:-/tmp}/gitall.XXXXXX") || return 1
    local -a pids=()
    local -a started=()

    for ((index = 0; index < ${#repos[@]}; index++)); do
        started[$index]=$SECONDS
        if [ "$parallel" = true ]; then
            (
                if git -C "${repos[$index]}" "${git_args[@]}" > "$temp_dir/$index.out" 2>&1; then
                    rc=0
                else
                    rc=$?
                fi
                printf '%s\n' "$rc" > "$temp_dir/$index.status"
            ) &
            pids[$index]=$!
        else
            if git -C "${repos[$index]}" "${git_args[@]}" > "$temp_dir/$index.out" 2>&1; then
                rc=0
            else
                rc=$?
            fi
            printf '%s\n' "$rc" > "$temp_dir/$index.status"
        fi
    done

    pending=${#repos[@]}
    completed=0
    while [ "$pending" -gt 0 ]; do
        local found=false
        for ((index = 0; index < ${#repos[@]}; index++)); do
            [ -f "$temp_dir/$index.status" ] || continue
            [ -n "${pids[$index]:-}" ] && wait "${pids[$index]}"
            rc=$(cat "$temp_dir/$index.status")
            elapsed=$((SECONDS - started[$index]))
            printf '[%d/%d] %s %s (%ds, exit %s)\n' "$((completed + 1))" "${#repos[@]}" \
                "$( [ "$rc" -eq 0 ] && printf 'SUCCESS' || printf 'FAILED' )" "${repos[$index]}" "$elapsed" "$rc"
            if [ -s "$temp_dir/$index.out" ]; then
                printf '%s\n' "=== ${repos[$index]} ==="
                cat "$temp_dir/$index.out"
            fi
            [ "$rc" -eq 0 ] || failed=true
            pids[$index]=""
            rm -f "$temp_dir/$index.status"
            completed=$((completed + 1))
            pending=$((pending - 1))
            found=true
        done
        [ "$found" = true ] || sleep 0.05
    done

    rm -rf "$temp_dir"
    [ "${failed:-false}" = true ] && return 1
    return 0
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    gitall "$@"
fi
