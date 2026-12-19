# Fish port of Omarchy's herdr split helper ($OMARCHY_PATH/default/bash/fns/herdr)
function _herdr_split --description 'Split a herdr-app pane and echo the id of the new pane'
    set -l pane_id $argv[1]
    set -l direction $argv[2]
    set -l ratio $argv[3]
    set -l cwd $argv[4]
    set -l cmd $argv[5]
    set -l container_px $argv[6]

    # pane.split inherits the pane's initial folder instead of the shell's live
    # PWD. Start fish with -C to cd first, run the optional command, and keep an
    # interactive prompt open when the command exits.
    set -l init_cmd "builtin cd "(string escape -- $cwd)
    if test -n "$cmd"
        set init_cmd "$init_cmd; and begin; $cmd; end"
    end

    set -l payload (jq -nc \
        --arg direction $direction \
        --arg pane $pane_id \
        --arg fish_path (status fish-path) \
        --arg init $init_cmd \
        '{direction: $direction, pane: $pane, argv: [$fish_path, "-C", $init]}')

    set -l new_pane (herdr-app do pane.split $payload | jq -r '.pane')
    or return 1
    if test -z "$new_pane" -o "$new_pane" = null
        return 1
    end

    # herdr-app always splits 50/50 and takes no ratio argument. Adjust the new
    # divider with pane.resize when the tab is on screen. Off-screen tabs return
    # an error, which we ignore so background layouts still complete.
    if test -n "$container_px" -a "$container_px" -gt 0
        set -l px (math "round(($ratio - 0.5) * $container_px)")
        if test "$px" -gt 0
            set -l resize_payload (jq -nc \
                --arg direction $direction \
                --arg pane $pane_id \
                --argjson px $px \
                '{direction: $direction, pane: $pane, px: $px}')
            herdr-app do pane.resize $resize_payload >/dev/null 2>&1
        else if test "$px" -lt 0
            # Move the new pane's near edge to shrink the anchor. Targeting the
            # new pane always moves the brand-new divider, even when the anchor
            # sits between two dividers in a multi-column grid.
            set -l resize_dir up
            if test "$direction" = right
                set resize_dir left
            end
            set -l resize_payload (jq -nc \
                --arg direction $resize_dir \
                --arg pane $new_pane \
                --argjson px (math "-$px") \
                '{direction: $direction, pane: $pane, px: $px}')
            herdr-app do pane.resize $resize_payload >/dev/null 2>&1
        end
    end

    echo $new_pane
end
