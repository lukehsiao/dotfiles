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

    set -l ctx (_herdr_context hdlm); or return 1
    set -l space_id $ctx[1]
    set -l orig_tab $ctx[2]
    set -l width_px $ctx[4]
    set -l height_px $ctx[5]
    set -l is_active $ctx[6]

    set -l agent (_resolve_agent $argv[1]); or return 1
    set -l second_agent $argv[2]

    set -l base_dir $PWD

    herdr-app do space.rename (jq -nc --arg id $space_id --arg name (path basename $base_dir) '{id: $id, name: $name}') >/dev/null

    set -l first_dir
    set -l created_tabs false
    for dir in $base_dir/*/
        set -l dirpath (path normalize $dir)

        if test -z "$first_dir"
            # Reuse the current tab for the first project after creating the rest.
            set first_dir $dirpath
            continue
        end

        set created_tabs true
        # Omit argv so tab.new starts herdr-core's default fish directly.
        # Passing argv to tab.new wraps it in the account login shell.
        set -l tab_payload (jq -nc \
            --arg space $space_id \
            --arg name (path basename $dirpath) \
            --arg folder $dirpath \
            --argjson focus "$is_active" \
            '{space: $space, name: $name, folder: $folder, focus: $focus}')
        set -l new_term (herdr-app do tab.new $tab_payload | jq -r '.terminal')
        or continue
        if test -z "$new_term" -o "$new_term" = null
            continue
        end

        # Give the new tab 50 ms to draw a frame so pane.resize can read its bounds.
        if test "$is_active" = true
            sleep 0.05
        end

        set -l editor_pane (herdr-app ls 2>/dev/null | jq -r --arg tid "$new_term" '
            first(
                .spaces[]
                | select(.machine == null)
                | .tabs[].terminals[]
                | select(.terminal == $tid)
                | .pane
            ) // empty
        ')
        if test -z "$editor_pane"
            continue
        end

        # Match hdl proportions: 85/15 vertical split and 70/30 horizontal split.
        _herdr_split $editor_pane down 0.85 $dirpath '' $height_px >/dev/null
        set -l agent_pane (_herdr_split $editor_pane right 0.7 $dirpath "$agent" $width_px)
        if test -n "$second_agent"
            _herdr_split $agent_pane down 0.5 $dirpath "$second_agent" >/dev/null
        end

        if test "$is_active" = true
            herdr-app do pane.focus (jq -nc --arg pane $editor_pane '{pane: $pane}') >/dev/null
        end

        # Send in the background so hc's prompt-settle wait does not block the
        # remaining tabs from opening.
        hc send "$new_term" "$EDITOR ." >/dev/null 2>&1 &
        disown $last_pid 2>/dev/null
    end

    if test "$created_tabs" = true -a "$is_active" = true
        herdr-app do tab.select (jq -nc --arg id $orig_tab '{id: $id}') >/dev/null
    end

    if test -n "$first_dir"
        builtin cd $first_dir
        and hdl $argv
    end
end
