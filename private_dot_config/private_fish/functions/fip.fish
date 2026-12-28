# Converted from Omarchy
# https://github.com/omacom/omarchy/blob/dev/default/bash/fns/ssh-port-forwarding
function fip --description "SSH port forward to host"
    set -l usage "Usage: fip <host> <port1> [port2] ..."
    if contains -- "$argv[1]" -h --help
        echo $usage
        return 0
    end
    if test (count $argv) -lt 2
        echo $usage >&2
        return 1
    end

    _ssh_forward start $argv
end
