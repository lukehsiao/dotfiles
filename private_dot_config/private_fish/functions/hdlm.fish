# Fish port of Omarchy's multi-project herdr layout ($OMARCHY_PATH/default/bash/fns/herdr)
function hdlm --description 'One hdl tab per subdirectory of the current directory'
    set -l usage "Usage: hdlm [agent] [second_agent] (no agent: your default agent)"
    if contains -- "$argv[1]" -h --help
        echo $usage
        return 0
    end
    if test (count $argv) -gt 2
        echo $usage >&2
        return 1
    end

    set -l ctx (_herdr context hdlm); or return 1
    set -l space_id $ctx[1]

    set -l agent (_resolve_agent $argv[1]); or return 1
    set -l second_agent $argv[2]

    set -l base_dir $PWD

    _herdr rename space $space_id (path basename $base_dir); or return 1

    set -l first_dir
    for dir in $base_dir/*/
        set -l dirpath (path normalize $dir)

        if test -z "$first_dir"
            # Reuse the current tab for the first project after creating the rest.
            set first_dir $dirpath
            continue
        end

        set -l editor_pane (_herdr tab $space_id (path basename $dirpath) $dirpath "$EDITOR ."); or continue

        # Match hdl proportions: 85/15 vertical split and 70/30 horizontal split.
        _herdr split $editor_pane down 0.85 $dirpath >/dev/null; or continue
        set -l agent_pane (_herdr split $editor_pane right 0.7 $dirpath "$agent"); or continue
        if test -n "$second_agent"
            _herdr split $agent_pane down 0.5 $dirpath "$second_agent" >/dev/null
        end
    end

    if test -n "$first_dir"
        builtin cd $first_dir
        and hdl $argv
    end
end
