#!/bin/bash
set -e

# Absolute path to the actual script, following any symlinks
SCRIPT_PATH=$(readlink -f -- "${BASH_SOURCE[0]}")
SCRIPT_DIR=$(dirname -- "$SCRIPT_PATH")

if ! [ -d ~/.local/share/bash-completion/completions ]; then
    mkdir -p ~/.local/share/bash-completion/completions
fi

SOURCE_COMP=$(realpath "${SOURCE_DIR}/vm-wrap_completion")
ln -sf "${SOURCE_COMP}" ~/.local/share/bash-completion/completions/vm

SOURCE_SCRIPT=$(realpath "${SOURCE_DIR}/vm-wrap.sh")
ln -sf "${SOURCE_SCRIPT}" ~/.local/bin/vm
