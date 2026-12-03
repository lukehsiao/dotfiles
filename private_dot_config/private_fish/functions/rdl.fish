# Fish port of Omarchy's herdr dev layout ($OMARCHY_PATH/default/bash/fns/herdr)
function rdl --description 'Rex dev layout: editor, agent, terminal'
    set -l usage "Usage: rdl [agent] [second_agent] (no agent: your default agent)"
    if contains -- "$argv[1]" -h --help
        echo $usage
        return 0
    end
    if test (count $argv) -gt 2
        echo $usage >&2
        return 1
    end
    if not set -q REX_BLOCK
        echo "You must start Rex to use rdl." >&2
        return 1
    end

    set -l agent (_resolve_agent $argv[1]); or return 1

    set -l current_dir $PWD

    # REX_BLOCK identifies the block we run in and stays stable even if
    # the focused block changes while the layout is being built.
    set -l editor_block $REX_BLOCK

    rex window rename (path basename $current_dir) >/dev/null

    # Drop splits that an earlier layout left behind if it failed midway.
    set -e _rex_splits

    # Terminal strip along the bottom 15%, leaving most height for the editor
    _rex_split $editor_block below 15 $current_dir >/dev/null

    # Agent column on the right 30%, wide enough for agent output
    set -l agent_block (_rex_split $editor_block right 30 $current_dir "$agent")

    if test -n "$argv[2]"
        _rex_split $agent_block below 50 $current_dir "$argv[2]" >/dev/null
    end

    # This shell is busy running rdl, so the text waits in the terminal and
    # runs once rdl returns.
    rex send -b $editor_block -- "$EDITOR ."; and rex send-key -b $editor_block enter

    _rex_restore_ratios
end
