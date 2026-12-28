# Converted from Omarchy
# https://github.com/omacom/omarchy/blob/dev/default/bash/fns/ssh-port-forwarding
function dip --description "Stop SSH port forwarding"
    set -l usage "Usage: dip <port1> [port2] ..."
    if contains -- "$argv[1]" -h --help
        echo $usage
        return 0
    end
    if test (count $argv) -eq 0
        echo $usage >&2
        return 1
    end

    _ssh_forward stop $argv
end
