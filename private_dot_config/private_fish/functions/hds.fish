# Fish port of Omarchy's herdr dev square ($OMARCHY_PATH/default/bash/fns/herdr)
function hds --description 'Herdr dev square: editor, diff watch, terminal, agent'
    set -l usage "Usage: hds [agent] (no agent: your default agent)"
    if contains -- "$argv[1]" -h --help
        echo $usage
        return 0
    end
    if test (count $argv) -gt 1
        echo $usage >&2
        return 1
    end

    set -l ctx (_herdr context hds); or return 1
    set -l tab_id $ctx[2]
    set -l editor_pane $ctx[3]

    set -l agent (_resolve_agent $argv[1]); or return 1

    set -l current_dir $PWD

    _herdr rename tab $tab_id (path basename $current_dir); or return 1

    # Even four-way square: editor top left, diff watch top right,
    # terminal bottom left, agent bottom right.
    set -l terminal_pane (_herdr split $editor_pane down 0.5 $current_dir); or return 1
    _herdr split $editor_pane right 0.5 $current_dir "hunk diff 'trunk()..@' --watch" >/dev/null; or return 1
    _herdr split $terminal_pane right 0.5 $current_dir "$agent" >/dev/null; or return 1

    eval "$EDITOR ."
end
