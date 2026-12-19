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

    set -l ctx (_herdr_context hdl); or return 1
    set -l tab_id $ctx[2]
    set -l editor_pane $ctx[3]
    set -l width_px $ctx[4]
    set -l height_px $ctx[5]
    set -l is_active $ctx[6]

    set -l agent (_resolve_agent $argv[1]); or return 1

    set -l current_dir $PWD

    herdr-app do tab.rename (jq -nc --arg id $tab_id --arg name (path basename $current_dir) '{id: $id, name: $name}') >/dev/null

    # Leave 15% of the tab height for the bottom terminal strip.
    _herdr_split $editor_pane down 0.85 $current_dir '' $height_px >/dev/null

    # Leave 30% of the tab width for the right agent column.
    set -l agent_pane (_herdr_split $editor_pane right 0.7 $current_dir "$agent" $width_px)

    if test -n "$argv[2]"
        _herdr_split $agent_pane down 0.5 $current_dir "$argv[2]" >/dev/null
    end

    if test "$is_active" = true
        herdr-app do pane.focus (jq -nc --arg pane $editor_pane '{pane: $pane}') >/dev/null
    end

    eval "$EDITOR ."
end
