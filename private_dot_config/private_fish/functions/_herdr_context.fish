# Locate the current terminal in herdr-app and print its space id, tab id,
# pane id, pane width and height in unzoomed pixels, and whether its tab is active.
function _herdr_context --description 'Resolve current herdr-app space, tab, pane, and size'
    set -l caller $argv[1]
    if not set -q HC_TERMINAL_ID; or not type -q herdr-app
        echo "You must start herdr-app to use $caller." >&2
        return 1
    end

    set -l ids (herdr-app ls 2>/dev/null | jq -r --arg tid "$HC_TERMINAL_ID" '
        first(
            .spaces[]
            | select(.machine == null) as $s
            | $s.tabs[] as $t
            | $t.terminals[]
            | select(.terminal == $tid)
            | [$s.id, $t.id, .pane]
        ) // empty | .[]
    ')
    if test (count $ids) -ne 3
        echo "You must start herdr-app to use $caller." >&2
        return 1
    end

    set -l status_json (herdr-app status 2>/dev/null)
    set -l active_tab (printf '%s\n' $status_json | jq -r '.tab // ""')
    set -l is_active false
    if test "$active_tab" = "$ids[2]"
        set is_active true
    end

    set -l width_px 0
    set -l height_px 0
    if type -q hc
        set -l term_json (hc get "$HC_TERMINAL_ID" --json 2>/dev/null)
        # pane.resize takes logical pixels at zoom 1. Divide font_size by zoom
        # to recover the base font size. A monospace cell is about 0.6 of that
        # size wide and 1.2 tall after accounting for split pane headers.
        set -l dims (jq -rn --argjson st "$status_json" --argjson tm "$term_json" '
            if ($st.zoom // 0) > 0 and ($st.font_size // 0) > 0 and ($tm.cols // 0) > 0 and ($tm.rows // 0) > 0 then
                ($st.font_size / $st.zoom) as $base
                | [($tm.cols * $base * 0.6 | round), ($tm.rows * $base * 1.2 | round)]
                | .[]
            else
                empty
            end
        ' 2>/dev/null)
        if test (count $dims) -eq 2
            set width_px $dims[1]
            set height_px $dims[2]
        end
    end

    printf '%s\n' $ids[1] $ids[2] $ids[3] $width_px $height_px $is_active
end
