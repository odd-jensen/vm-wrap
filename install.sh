#!/bin/bash
set -e

SOURCE_DIR=$(dirname -- "${BASH_SOURCE[0]}")

if ! [ -d ~/.local/share/bash-completion/completions ]; then
    mkdir -p ~/.local/share/bash-completion/completions
fi

SOURCE_COMP=$(realpath "${SOURCE_DIR}/vm-wrap_completion")
ln -sf "${SOURCE_COMP}" ~/.local/share/bash-completion/completions/vm

SOURCE_SCRIPT=$(realpath "${SOURCE_DIR}/vm-wrap.sh")
ln -sf "${SOURCE_SCRIPT}" ~/.local/bin/vm
