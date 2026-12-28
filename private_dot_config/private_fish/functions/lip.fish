# Converted from Omarchy
# https://github.com/omacom/omarchy/blob/dev/default/bash/fns/ssh-port-forwarding
function lip --description "List active SSH port forwards"
    set -l usage "Usage: lip"
    if contains -- "$argv[1]" -h --help
        echo $usage
        return 0
    end
    if test (count $argv) -gt 0
        echo $usage >&2
        return 1
    end

    if not _ssh_forward list
        echo "No active forwards"
    end
end
