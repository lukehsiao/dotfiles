# Drive herdr-app spaces, tabs, and splits through local herdr-core (hc) so
# layout functions work identically in local and remote herdr-app sessions.
function _herdr --description 'Manage herdr-app layout state through herdr-core'
    set -l op $argv[1]
    set -l args $argv[2..]

    switch "$op"
        case context
            set -l caller $args[1]
            if not type -q hc; or not type -q jq
                echo "$caller requires hc and jq." >&2
                return 1
            end

            set -l ids
            if set -q HC_TERMINAL_ID
                set ids (__herdr_locate "$HC_TERMINAL_ID" 2>/dev/null)
            end
            if test (count $ids) -ne 3
                echo "You must start herdr-app to use $caller." >&2
                return 1
            end

            printf '%s\n' $ids[1] $ids[2] $ids[3]

        case rename
            set -l kind $args[1]
            set -l id $args[2]
            set -l name $args[3]
            switch "$kind"
                case space
                    __herdr_mutate '
                        if any(.spaces[]?; .id == $id) then
                            (.spaces[] | select(.id == $id) | .name) = $name
                        else
                            error("space not found")
                        end
                    ' --arg id "$id" --arg name "$name"
                case tab
                    __herdr_mutate '
                        if any(.spaces[]?.tabs[]?; .id == $id) then
                            (.spaces[]?.tabs[]? | select(.id == $id) | .name) = $name
                        else
                            error("tab not found")
                        end
                    ' --arg id "$id" --arg name "$name"
                case '*'
                    echo "_herdr rename: unknown kind '$kind'" >&2
                    return 1
            end

        case split
            set -l pane_id $args[1]
            set -l direction $args[2]
            set -l ratio $args[3]
            set -l cwd $args[4]
            set -l cmd $args[5]

            set -l axis
            switch "$direction"
                case right
                    set axis row
                case down
                    set axis column
                case '*'
                    echo "_herdr split: invalid direction '$direction'" >&2
                    return 1
            end

            if not jq -en --argjson ratio "$ratio" '($ratio | type) == "number" and $ratio > 0 and $ratio < 1' >/dev/null 2>&1
                echo "_herdr split: ratio must be between 0 and 1, got '$ratio'" >&2
                return 1
            end

            set -l new_pane (__herdr_id p)
            set -l split_id (__herdr_id s)

            # Add the pane to a split that has the same axis to keep sibling weights.
            set -l filter '
                def new_block: {id: $new_pane, type: "block", content: {terminal: $tid}};
                def wrap:
                    {
                        id: $split_id,
                        type: $axis,
                        children: [
                            . + {size: {weight: $ratio}},
                            new_block + {size: {weight: (1 - $ratio)}}
                        ]
                    }
                    + (if has("size") then {size} else {} end);
                def split_tree:
                    if .type == $axis and any(.children[]?; .id == $pane_id and .size.px == null) then
                        .children |= [
                            .[] | if .id == $pane_id then
                                (.size.weight // 1) as $w
                                | (. + {size: {weight: ($w * $ratio)}}),
                                  (new_block + {size: {weight: ($w * (1 - $ratio))}})
                            else
                                .
                            end
                        ]
                    else
                        .children[]? |= (if .id == $pane_id then wrap else split_tree end)
                    end;

                if any(.spaces[]?.tabs[]?.root | .. | objects | .children[]?; .id? == $pane_id) then
                    (.spaces[]?.tabs[]?.root | select(.)) |= split_tree
                else
                    error("pane not found")
                end
            '

            __herdr_add_pane "$cwd" "$cmd" "$filter" \
                --arg pane_id "$pane_id" \
                --arg new_pane "$new_pane" \
                --arg split_id "$split_id" \
                --arg axis "$axis" \
                --argjson ratio "$ratio"

        case tab
            set -l space_id $args[1]
            set -l name $args[2]
            set -l cwd $args[3]
            set -l cmd $args[4]

            set -l tab_id (__herdr_id tb)
            set -l pane_id (__herdr_id p)

            # herdr-app gives the root row the same id as its tab.
            set -l filter '
                if any(.spaces[]?; .id == $space_id) then
                    (.spaces[] | select(.id == $space_id) | .tabs) += [{
                        id: $tab_id,
                        name: $name,
                        root: {
                            id: $tab_id,
                            type: "row",
                            children: [{
                                id: $pane_id,
                                type: "block",
                                content: {terminal: $tid}
                            }]
                        }
                    }]
                else
                    error("space not found")
                end
            '

            __herdr_add_pane "$cwd" "$cmd" "$filter" \
                --arg space_id "$space_id" \
                --arg tab_id "$tab_id" \
                --arg pane_id "$pane_id" \
                --arg name "$name"

        case '*'
            echo "_herdr: unknown operation '$op'" >&2
            return 1
    end
end

function __herdr_get
    printf '{"jsonrpc":"2.0","id":1,"method":"doc.get","params":{"name":"herdr-app"}}\n' | hc connect
end

function __herdr_locate
    set -l tid $argv[1]
    set -l resp (__herdr_get); or return 1
    printf '%s\n' $resp | jq -r --arg tid "$tid" '
        first(
            .result.value.spaces[]? as $s
            | $s.tabs[]? as $t
            | $t.root
            | ..
            | objects
            | select(.type? == "block" and .content?.terminal? == $tid)
            | [$s.id, $t.id, .id]
        ) // empty | .[]
    '
end

function __herdr_mutate
    set -l filter $argv[1]
    set -l jq_args $argv[2..]
    set -l rpc_filter 'if .result.value == null then error("herdr-app layout document is unavailable") else .result end | {jsonrpc: "2.0", id: 1, method: "doc.set", params: {name: "herdr-app", version, value: (.value | '$filter')}}'

    # Another client can write between our read and our write. Read again and
    # retry. Five attempts cover a short burst of edits.
    set -l max_attempts 5
    set -l attempt 0
    while test $attempt -lt $max_attempts
        set attempt (math $attempt + 1)

        set -l req (__herdr_get | jq -c $jq_args "$rpc_filter")
        set -l ps $pipestatus
        if test $ps[1] -ne 0 -o $ps[2] -ne 0 -o -z "$req"
            return 1
        end

        set -l set_resp (printf '%s\n' $req | hc connect); or return 1
        if printf '%s\n' $set_resp | jq -e '.result.version != null' >/dev/null 2>&1
            return 0
        end

        set -l err_kind (printf '%s\n' $set_resp | jq -r '.error.data.kind // empty' 2>/dev/null)
        if test "$err_kind" = conflict
            continue
        end

        set -l err_msg (printf '%s\n' $set_resp | jq -r '.error.message // empty' 2>/dev/null)
        if test -z "$err_msg"
            set err_msg "unknown error"
        end
        echo "_herdr: doc.set failed: $err_msg" >&2
        return 1
    end

    echo "_herdr: doc.set conflicted after $max_attempts attempts." >&2
    return 1
end

function __herdr_add_pane
    set -l cwd $argv[1]
    set -l cmd $argv[2]
    set -l filter $argv[3]
    set -l jq_args $argv[4..]

    set -l tid (__herdr_spawn "$cwd" "$cmd"); or return 1
    if __herdr_mutate "$filter" --arg tid "$tid" $jq_args
        # Set labels after doc.set. herdr-app adds a pane for any labeled
        # terminal that is not in the layout.
        set -l loc (__herdr_locate "$tid")
        if test (count $loc) -eq 3
            hc label "$tid" "herdr.space=$loc[1]" "herdr.tab=$loc[2]" >/dev/null 2>&1
            echo $loc[3]
            return 0
        end
        echo "_herdr: the new pane is not in the layout." >&2
    end

    hc kill "$tid" >/dev/null 2>&1
    hc rm "$tid" >/dev/null 2>&1
    return 1
end

function __herdr_spawn
    set -l cwd $argv[1]
    set -l cmd $argv[2]

    set -l out
    if test -n "$cmd"
        # Start interactive fish with -C so config.fish loads before $cmd runs.
        # The shell stays open when $cmd exits.
        set out (hc run --bg --keep --no-parent --json --cwd "$cwd" -- (status fish-path) -C "$cmd"); or return 1
    else
        set out (hc run --bg --keep --no-parent --json --cwd "$cwd"); or return 1
    end

    set -l tid (printf '%s\n' $out | jq -r '.address // empty')
    if test -z "$tid"
        return 1
    end
    echo $tid
end

function __herdr_id
    set -l prefix $argv[1]
    # 16 random bytes (32 hex chars) match herdr-app's generated node IDs.
    set -l hex (od -An -tx1 -N16 /dev/urandom | string replace -ra '[^0-9a-f]' '' | string join '')
    echo "$prefix$hex"
end
