# Fish port of Omarchy's herdr dev layout ($OMARCHY_PATH/default/bash/fns/herdr)
function hdl --description 'Herdr dev layout: editor, agent, terminal'
    set -l usage "Usage: hdl [agent] [second_agent] (no agent: your default agent)"
    if contains -- "$argv[1]" -h --help
        echo $usage
        return 0
    end
    if test (count $argv) -gt 2
        echo $usage >&2
        return 1
    end

    set -l ctx (_herdr context hdl); or return 1
    set -l tab_id $ctx[2]
    set -l editor_pane $ctx[3]

    set -l agent (_resolve_agent $argv[1]); or return 1

    set -l current_dir $PWD

    _herdr rename tab $tab_id (path basename $current_dir); or return 1

    # Leave 15% of the tab height for the bottom terminal strip.
    _herdr split $editor_pane down 0.85 $current_dir >/dev/null; or return 1

    # Leave 30% of the tab width for the right agent column.
    set -l agent_pane (_herdr split $editor_pane right 0.7 $current_dir "$agent"); or return 1

    if test -n "$argv[2]"
        _herdr split $agent_pane down 0.5 $current_dir "$argv[2]" >/dev/null; or return 1
    end

    eval "$EDITOR ."
end
