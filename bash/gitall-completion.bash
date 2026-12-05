_gitall_completions() {
    local cur prev words cword
    COMPREPLY=()
    cur=${COMP_WORDS[COMP_CWORD]}
    prev=${COMP_WORDS[COMP_CWORD-1]}
    words=("${COMP_WORDS[@]:1:COMP_CWORD}")

    if [ "$COMP_CWORD" -eq 1 ]; then
        COMPREPLY=( $(compgen -W 'list ls pull fetch checkout create config help -p --parallel --seq --sequential' -- "$cur") )
        return
    fi

    if [ "${COMP_WORDS[1]}" = config ]; then
        if [ "$COMP_CWORD" -eq 2 ]; then
            COMPREPLY=( $(compgen -W 'parallel' -- "$cur") )
        elif [ "$COMP_CWORD" -eq 3 ] && [ "${COMP_WORDS[2]}" = parallel ]; then
            COMPREPLY=( $(compgen -W 'true false' -- "$cur") )
        fi
        return
    fi

    if [ "${COMP_WORDS[1]}" = checkout ]; then
        if [ "$COMP_CWORD" -eq 2 ]; then
            local branch
            local -a branches=()
            for dir in */.git; do
                [ -d "$dir" ] || continue
                branch=$(git -C "${dir%/.git}" branch --format='%(refname:short)' 2>/dev/null)
                while IFS= read -r line; do
                    [ -n "$line" ] && branches+=("$line")
                done <<EOF
$branch
EOF
            done
            local branch_list
            branch_list=$(printf '%s\n' "${branches[@]}" | sort -u)
            COMPREPLY=( $(compgen -W "$branch_list" -- "$cur") )
            return
        fi
    fi

    local repos=""
    for dir in */.git; do
        [ -d "$dir" ] || continue
        repos="$repos ${dir%/.git}"
    done
    COMPREPLY=( $(compgen -W "-s --select -p --parallel --seq --sequential -h --help $repos" -- "$cur") )
}
complete -F _gitall_completions gitall
