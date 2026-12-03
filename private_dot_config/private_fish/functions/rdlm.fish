# Fish port of Omarchy's multi-project herdr layout ($OMARCHY_PATH/default/bash/fns/herdr)
function rdlm --description 'One rdl tab per subdirectory of the current directory'
    set -l usage "Usage: rdlm [agent] [second_agent] (no agent: your default agent)"
    if contains -- "$argv[1]" -h --help
        echo $usage
        return 0
    end
    if test (count $argv) -gt 2
        echo $usage >&2
        return 1
    end
    if not set -q REX_BLOCK
        echo "You must start Rex to use rdlm." >&2
        return 1
    end

    set -l base_dir $PWD

    rex session rename (path basename $base_dir) >/dev/null

    # The block's shell parses the queued command, so every piece is escaped:
    # agent arguments may carry flags and spaces, directory names may carry
    # quotes.
    set -l rdl_command (string join ' ' (string escape -- rdl $argv))

    set -l first true
    for dir in $base_dir/*/
        set -l dirpath (path normalize $dir)

        if test $first = true
            # Reuse the current tab for the first project
            # This shell is busy running rdlm, so the text waits in the
            # terminal and runs once rdlm returns.
            rex send -b $REX_BLOCK -- "cd "(string escape -- $dirpath)" && $rdl_command"
            and rex send-key -b $REX_BLOCK enter
            set first false
        else
            rex window new -c $dirpath --focus=false --shell=none -- (_rex_fish $rdl_command) >/dev/null
        end
    end
end
