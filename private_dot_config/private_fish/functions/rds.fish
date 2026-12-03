# Fish port of Omarchy's herdr dev square ($OMARCHY_PATH/default/bash/fns/herdr)
function rds --description 'Rex dev square: editor, diff watch, terminal, agent'
    set -l usage "Usage: rds [agent] (no agent: your default agent)"
    if contains -- "$argv[1]" -h --help
        echo $usage
        return 0
    end
    if test (count $argv) -gt 1
        echo $usage >&2
        return 1
    end
    if not set -q REX_BLOCK
        echo "You must start Rex to use rds." >&2
        return 1
    end

    set -l agent (_resolve_agent $argv[1]); or return 1

    set -l current_dir $PWD
    set -l editor_block $REX_BLOCK

    rex window rename (path basename $current_dir) >/dev/null

    # Drop splits that an earlier layout left behind if it failed midway.
    set -e _rex_splits

    # Even four-way square: editor top left, diff watch top right,
    # terminal bottom left, agent bottom right
    set -l terminal_block (_rex_split $editor_block below 50 $current_dir)
    _rex_split $editor_block right 50 $current_dir "hunk diff 'trunk()..@' --watch" >/dev/null
    _rex_split $terminal_block right 50 $current_dir "$agent" >/dev/null

    # This shell is busy running rds, so the text waits in the terminal and
    # runs once rds returns.
    rex send -b $editor_block -- "$EDITOR ."; and rex send-key -b $editor_block enter

    _rex_restore_ratios
end
