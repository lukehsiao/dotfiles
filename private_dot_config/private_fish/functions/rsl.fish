# Fish port of Omarchy's herdr swarm layout ($OMARCHY_PATH/default/bash/fns/herdr)
function rsl --description 'Rex swarm layout: the same command tiled across N blocks'
    set -l usage "Usage: rsl <pane_count> [command] (no command: your default agent)"
    if contains -- "$argv[1]" -h --help
        echo $usage
        return 0
    end
    if not string match --quiet --regex '^[1-9][0-9]*$' -- "$argv[1]"
        echo $usage >&2
        return 1
    end
    if not set -q REX_BLOCK
        echo "You must start Rex to use rsl." >&2
        return 1
    end

    set -l count $argv[1]
    set -l cmd (_resolve_agent $argv[2]); or return 1

    set -l current_dir $PWD

    rex window rename (path basename $current_dir) >/dev/null

    # Drop splits that an earlier layout left behind if it failed midway.
    set -e _rex_splits

    # Tile into a grid: ceil(sqrt(count)) columns, rows spread across them
    set -l cols (math "ceil(sqrt($count))")

    # Even columns come from splitting the rightmost one, which still spans
    # cols-k+1 columns of width, and giving the new block all but one of
    # them. That keeps the list in left-to-right order. Rex takes whole
    # percents, so uneven shares round. These loops count explicitly because
    # `seq 0` prints nothing with GNU seq but "1 0" with BSD seq, which would
    # add a stray split on macOS.
    set -l columns $REX_BLOCK
    set -l k 1
    while test $k -lt $cols
        set -l remaining (math $cols - $k + 1)
        set -a columns (_rex_split $columns[-1] right (math "round(100 * ($remaining - 1) / $remaining)") $current_dir "$cmd")
        set k (math $k + 1)
    end

    # Split each column into its share of rows, again evenly and top-to-bottom.
    # The first count % cols columns take the extra row.
    set -l index 0
    while test $index -lt $cols
        set -l rows (math "floor($count / $cols)")
        if test $index -lt (math "$count % $cols")
            set rows (math $rows + 1)
        end

        set -l last $columns[(math $index + 1)]

        set -l j 1
        while test $j -lt $rows
            set -l remaining (math $rows - $j + 1)
            set last (_rex_split $last below (math "round(100 * ($remaining - 1) / $remaining)") $current_dir "$cmd")
            set j (math $j + 1)
        end

        set index (math $index + 1)
    end

    # Every split starts with the command. This shell is busy running rsl,
    # so the text waits in the terminal and runs once rsl returns.
    rex send -b $REX_BLOCK -- "$cmd"; and rex send-key -b $REX_BLOCK enter

    _rex_restore_ratios
end
