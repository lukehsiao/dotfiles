# Fish port of Omarchy's herdr split helper ($OMARCHY_PATH/default/bash/fns/herdr)
function _rex_split --description 'Split a Rex block into a fish block and echo its id'
    set -l block_id $argv[1]
    set -l direction $argv[2]
    set -l percent $argv[3]
    set -l cwd $argv[4]
    set -l cmd $argv[5]

    # The percent is the share the new block takes, so 15 below gives the new
    # block the bottom 15%. Herdr and tmux layouts state the inverse share.
    set -l new_block (rex split -b $block_id --split=$direction --ratio $percent -c $cwd --focus=false \
        --json --shell=none -- (_rex_fish $cmd) |
        jq -r '.block_ids[0]')
    or return 1

    # The Rex app resets a new split to 50% when the split appears in the
    # tab that it shows. _rex_restore_ratios uses this list to set the
    # ratios again after that reset.
    set -ga _rex_splits "$block_id $new_block $direction $percent"
    echo $new_block
end
