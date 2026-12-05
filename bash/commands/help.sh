_gitall_help() {
    case "${1:-}" in
        list|ls)
            cat <<'EOF'

gitall list (or ls) - List Git repositories in the current project folder

Usage:
  gitall list [-s | --select]
  gitall ls [-s | --select]

Flags:
  -s, --select         Interactively choose repositories
  -h, --help           Show this help message

Examples:
  gitall list
  gitall ls -s
EOF
            ;;
        pull)
            cat <<'EOF'

gitall pull - Pull latest changes across repositories

Usage:
  gitall pull [-s | --select] [-p | --parallel | --seq | --sequential] [repo ...]

Examples:
  gitall pull
  gitall pull api web
  gitall pull -s
  gitall pull --parallel
EOF
            ;;
        fetch)
            cat <<'EOF'

gitall fetch - Fetch all remotes and prune deleted branches

Usage:
  gitall fetch [-s | --select] [-p | --parallel | --seq | --sequential] [repo ...]

Examples:
  gitall fetch
  gitall fetch api web
  gitall fetch --select
EOF
            ;;
        checkout)
            cat <<'EOF'

gitall checkout - Switch repositories to an existing branch

Usage:
  gitall checkout <branch> [-s | --select] [-p | --parallel | --seq | --sequential] [repo ...]

Examples:
  gitall checkout main
  gitall checkout develop Workflow Api
  gitall checkout develop -s
EOF
            ;;
        create)
            cat <<'EOF'

gitall create - Create and switch to a new branch

Usage:
  gitall create <branch> [-s | --select] [-p | --parallel | --seq | --sequential] [repo ...]

Examples:
  gitall create feature/auth
  gitall create hotfix/api Api Web
EOF
            ;;
        config)
            cat <<'EOF'

gitall config - View or update global configuration in ~/.gitallconfig

Usage:
  gitall config
  gitall config parallel true|false
EOF
            ;;
        *)
            cat <<'EOF'

gitall - Run Git commands across repositories in the current project folder

Usage:
  gitall <command> [arguments] [repo ...] [-s | --select] [-p | --parallel | --seq | --sequential] [-h | --help]
  gitall config [parallel true|false]

Commands:
  list, ls               List repository branch and status
  pull                   Pull the latest changes
  fetch                  Fetch remotes and prune deleted branches
  checkout <branch>      Switch to an existing branch
  create <branch>        Create and switch to a new branch
  config                 View or update global configuration
  help [command]         Show help

Examples:
  gitall list
  gitall pull api web
  gitall checkout main -s
  gitall create feature/auth Api
  gitall pull --parallel
  gitall pull --sequential
  gitall config parallel true
  gitall checkout --help
EOF
            ;;
    esac
}
