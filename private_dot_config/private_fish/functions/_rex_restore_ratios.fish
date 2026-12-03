function _rex_restore_ratios --description 'Set the ratio of each split that _rex_split made, then forget them'
    # The Rex app resets each new split in the tab it shows to 50%, about
    # 150 ms after the split appears. Call this after the last split and its
    # other commands, so that the reset has already happened.
    for split in $_rex_splits
        set -l fields (string split ' ' -- $split)
        set -l anchor_block $fields[1]
        set -l new_block $fields[2]
        set -l direction $fields[3]
        set -l percent $fields[4]

        # resize_pane sets the share of the block on the left or on top.
        set -l orientation horizontal
        if contains -- $direction above below
            set orientation vertical
        end
        set -l before $anchor_block
        set -l after $new_block
        set -l ratio (math "(100 - $percent) / 100")
        if contains -- $direction left above
            set before $new_block
            set after $anchor_block
            set ratio (math "$percent / 100")
        end

        rex api call -s $anchor_block session.resize_pane (jq -nc \
            --arg before $before --arg after $after --arg orientation $orientation \
            --argjson ratio $ratio \
            '{before_block_id: $before, after_block_id: $after, direction: $orientation, ratio: $ratio}') >/dev/null
    end
    set -e _rex_splits
end
