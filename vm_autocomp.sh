__vm_auto_comp() {
    local cur prev

    cur=${COMP_WORDS[COMP_CWORD]}
    prev=${COMP_WORDS[COMP_CWORD-1]}

    case ${COMP_CWORD} in
      1)
        # Base-level completion: show subcommands
        COMPREPLY=($(compgen -W "make del list" -- ${cur}))
        ;;
      2)
        # Inner completion
        case ${prev} in
          del)
            COMPREPLY=($(compgen -W "$(sudo virsh list --all --name)" -- ${cur}))
            ;;
          list)
            COMPREPLY=($(compgen -W "ip" -- ${cur}))
            ;;
        esac
        ;;
      *)
        # All other cases: provide no completion
        COMPREPLY=()
        ;;
    esac
}
# `foo` <tab> <tab> would show autocomplete above wordlist
complete -F __vm_auto_comp vm
# If you want simplest wordlist, use below instead:
#complete -W "make del list" ./vm.sh
