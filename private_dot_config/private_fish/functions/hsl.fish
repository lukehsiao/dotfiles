# Fish port of Omarchy's herdr swarm layout ($OMARCHY_PATH/default/bash/fns/herdr)
function hsl --description 'Herdr swarm layout: the same command tiled across N panes'
    set -l usage "Usage: hsl <pane_count> [command] (no command: your default agent)"
    if contains -- "$argv[1]" -h --help
        echo $usage
        return 0
    end
    if not string match --quiet --regex '^[1-9][0-9]*$' -- "$argv[1]"
        echo $usage >&2
        return 1
    end

    set -l ctx (_herdr context hsl); or return 1
    set -l tab_id $ctx[2]
    set -l root_pane $ctx[3]

    set -l count $argv[1]
    set -l cmd (_resolve_agent $argv[2]); or return 1

    set -l current_dir $PWD

    _herdr rename tab $tab_id (path basename $current_dir); or return 1

    # Tile into a grid: ceil(sqrt(count)) columns, rows spread across them.
    set -l cols (math "ceil(sqrt($count))")

    # Even columns come from splitting the rightmost one off at 1/(cols-k+1)
    # each time, which keeps the list in left-to-right order. These loops count
    # explicitly because `seq 0` prints nothing with GNU seq but "1 0" with BSD
    # seq, which would add a stray split on macOS.
    set -l columns $root_pane
    set -l k 1
    while test $k -lt $cols
        set -l ratio (math -s4 "1 / ($cols - $k + 1)")
        set -l next_col (_herdr split $columns[-1] right $ratio $current_dir "$cmd"); or return 1
        set -a columns $next_col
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
            set -l ratio (math -s4 "1 / ($rows - $j + 1)")
            set last (_herdr split $last down $ratio $current_dir "$cmd"); or return 1
            set j (math $j + 1)
        end

        set index (math $index + 1)
    end

    eval "$cmd"
end
