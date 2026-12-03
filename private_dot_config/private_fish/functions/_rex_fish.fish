function _rex_fish --description 'Print the argv that starts a login fish, optionally running a command first'
    # Terminals that the rex CLI opens use the account login shell, not the
    # Rex for Mac startup command, so they need fish named here. With -C,
    # fish runs the command after its config loads and then gives a prompt
    # when the command exits, as typing it into a ready shell would. Keys
    # sent to a new terminal before fish is ready are lost.
    set -l argv_out (status fish-path) --login
    if test -n "$argv[1]"
        set -a argv_out -C $argv[1]
    end
    printf '%s\n' $argv_out
end
