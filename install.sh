#!/usr/bin/env bash
set -e

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
BIN_DIR=${HOME}/.local/bin
mkdir -p "$BIN_DIR"
install -m 755 "$SCRIPT_DIR/bash/gitall.sh" "$BIN_DIR/gitall"
mkdir -p "$HOME/.local/share/gitall/commands"
install -m 755 "$SCRIPT_DIR/bash/commands/"*.sh "$HOME/.local/share/gitall/commands/"
mkdir -p "$HOME/.local/share/bash-completion/completions"
cp "$SCRIPT_DIR/bash/gitall-completion.bash" "$HOME/.local/share/bash-completion/completions/gitall"

printf 'gitall installed to %s/gitall\n' "$BIN_DIR"
printf 'Add this line to ~/.bashrc (or ~/.zshrc):\n'
printf '  source %s/.local/share/bash-completion/completions/gitall\n' "$HOME"
printf 'Ensure %s is in your PATH.\n' "$BIN_DIR"
