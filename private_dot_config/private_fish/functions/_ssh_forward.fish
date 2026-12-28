# Manage and inspect SSH local port forwards and local TCP listeners across
# Linux and macOS for fip, dip, and lip.
function _ssh_forward --description "Manage and inspect SSH local port forwards"
    set -l op $argv[1]
    set -l args $argv[2..]

    switch "$op"
        case start
            __ssh_forward_start $args
        case stop
            __ssh_forward_stop $args
        case list
            __ssh_forward_list
        case '*'
            echo "_ssh_forward: unknown operation '$op'" >&2
            return 1
    end
end

function __ssh_forward_validate_ports
    if test (count $argv) -eq 0
        echo "_ssh_forward: missing port" >&2
        return 1
    end

    # TCP port numbers range from 1 to 65535.
    set -l max_port 65535
    set -l failed false
    for port in $argv
        if not string match -qr -- '^[1-9][0-9]{0,4}$' $port; or test $port -gt $max_port
            echo "Invalid port '$port' (expected 1-$max_port)" >&2
            set failed true
        end
    end
    if $failed
        return 1
    end
    return 0
end

# Emit tab-separated records: pid, local_port, formatted label, and bind scope
# ("loopback" for loopback/wildcard binds, "other" for specific interfaces).
function __ssh_forward_scan
    set -l filter_port $argv[1]
    set -l tab \t
    set -l entries

    # OpenSSH single-letter options from ssh(1). L is handled separately below.
    set -l bool_flags 46AaCfGgKkMNnqsTtVvXxYyZ
    set -l arg_flags BbcDEeFIiJlmOoPpQRSWw

    # BSD pgrep lacks Linux's -a flag, so it only prints bare PIDs on macOS.
    # Pass -ww so ps does not truncate long ssh command lines at 80 columns.
    for line in (ps -axwwo pid=,command=)
        set -l row (string match -r --groups-only -- '^\s*([0-9]+)\s+(.+)$' $line)
        or continue
        set -l pid $row[1]
        set -l cmd $row[2]

        # ps strips shell quoting, so option values with spaces cannot be
        # recovered reliably.
        set -l tokens (string match -ra -- '\S+' $cmd)
        if not string match -qr -- '^(\S*/)?ssh$' $tokens[1]
            continue
        end

        set -l host ""
        set -l specs
        set -l i 2
        set -l n (count $tokens)
        while test $i -le $n
            set -l tok $tokens[$i]
            if test "$tok" = --
                set i (math $i + 1)
                if test -z "$host"; and test $i -le $n
                    set host $tokens[$i]
                end
                break
            else if string match -qr -- "^-[$bool_flags]*L\$" $tok
                set i (math $i + 1)
                if test $i -le $n
                    set -a specs $tokens[$i]
                end
            else if set -l inline (string match -r --groups-only -- "^-[$bool_flags]*L(.+)\$" $tok)
                set -a specs $inline
            else if string match -qr -- "^-[$bool_flags]*[$arg_flags]\$" $tok
                set i (math $i + 1)
            else if not string match -qr -- '^-' $tok
                if test -z "$host"
                    set host $tok
                else
                    # The second non-option token starts the remote command, so
                    # later -L flags belong to that command, not to ssh.
                    break
                end
            end
            set i (math $i + 1)
        end

        if test (count $specs) -eq 0; or test -z "$host"
            continue
        end

        for spec in $specs
            set -l m (string match -r --groups-only -- '^(?:([^:\s]*|\[[^\]]+\]):)?([0-9]+):(\[[^\]]+\]|[^:\s]+):([0-9]+)$' $spec)
            or continue

            set -l bind_addr ""
            set -l local_port
            set -l target_host
            set -l remote_port
            set -l display_bind localhost
            set -l scope loopback

            if test (count $m) -eq 4
                set bind_addr $m[1]
                set local_port $m[2]
                set target_host $m[3]
                set remote_port $m[4]
                if test -z "$bind_addr"; or test "$bind_addr" = '*'
                    set display_bind '*'
                else if contains -- $bind_addr localhost 127.0.0.1 '[::1]'
                    set display_bind localhost
                else if contains -- $bind_addr 0.0.0.0 '[::]'
                    set display_bind $bind_addr
                else
                    set display_bind $bind_addr
                    set scope other
                end
            else
                set local_port $m[1]
                set target_host $m[2]
                set remote_port $m[3]
            end

            if test -n "$filter_port"; and test "$local_port" != "$filter_port"
                continue
            end

            set -l dest
            if contains -- $target_host localhost 127.0.0.1 '[::1]'
                set dest "$host:$remote_port"
            else
                set dest "$target_host:$remote_port (via $host)"
            end
            set -l label "$display_bind:$local_port -> $dest"
            set -a entries (string join $tab -- $pid $local_port $label $scope)
        end
    end

    if test (count $entries) -gt 0
        printf '%s\n' $entries | sort -t $tab -k2,2n -k1,1n
    end
end

function __ssh_forward_list
    set -l tab \t
    set -l entries (__ssh_forward_scan)
    if test (count $entries) -eq 0
        return 1
    end

    for entry in $entries
        set -l parts (string split $tab -- $entry)
        echo "Forwarding $parts[3] (pid $parts[1])"
    end
    return 0
end

# Inspect loopback and wildcard TCP listeners on a port.
# Prints tab-separated "pid\tcmd" lines for visible owners.
# Returns 0 if a listener exists (even with hidden owner), 1 if free, and 2 if
# neither ss nor lsof is installed.
function __ssh_forward_listeners
    set -l port $argv[1]
    set -l tab \t
    # Only loopback and wildcard listeners conflict with ssh -L.
    # Include IPv4-mapped IPv6 forms that dual-stack sockets expose in ss.
    set -l loopback_re '^(?:127\.0\.0\.1|\[::1\]|::1|\[::ffff:127\.0\.0\.1\]|::ffff:127\.0\.0\.1|0\.0\.0\.0|\[::\]|::|\[::ffff:0\.0\.0\.0\]|::ffff:0\.0\.0\.0|\*)(?:%[^:]+)?:[0-9]+$'
    set -l found false
    set -l seen_pids

    if type -q ss
        for line in (ss -H -tlnp "sport = :$port" 2>/dev/null)
            set -l cols (string match -ra -- '\S+' $line)
            # ss -H -tlnp puts the local address:port in column 4.
            if test (count $cols) -lt 4
                continue
            end
            set -l local_addr $cols[4]
            if not string match -qr -- $loopback_re $local_addr
                continue
            end
            set found true
            set -l proc (string match -r --groups-only -- 'users:\(\("([^"]+)",pid=([0-9]+)' $line)
            if test (count $proc) -eq 2; and not contains -- $proc[2] $seen_pids
                set -a seen_pids $proc[2]
                string join $tab -- $proc[2] $proc[1]
            end
        end
    else if type -q lsof
        set -l pid ""
        set -l cmd ""
        for line in (lsof -F pcn -nP -iTCP:$port -sTCP:LISTEN 2>/dev/null)
            set -l tag (string sub -l 1 -- $line)
            set -l val (string sub -s 2 -- $line)
            switch $tag
                case p
                    set pid $val
                    set cmd ""
                case c
                    set cmd $val
                case n
                    if string match -qr -- $loopback_re $val
                        set found true
                        if test -n "$pid"; and not contains -- $pid $seen_pids
                            set -a seen_pids $pid
                            string join $tab -- $pid $cmd
                        end
                    end
            end
        end
    else
        return 2
    end

    if $found
        return 0
    end
    return 1
end

# Check whether a local port is already bound.
# Prints one or more human-readable descriptions and returns 0 when in use.
# Returns 1 when free.
function __ssh_forward_in_use
    set -l port $argv[1]
    set -l tab \t
    set -l listeners (__ssh_forward_listeners $port)
    set -l lstatus $status

    if test $lstatus -eq 1
        return 1
    end

    if test $lstatus -eq 2
        # Neither ss nor lsof is available. Fall back to ps for loopback forwards.
        set -l found false
        for entry in (__ssh_forward_scan $port)
            set -l parts (string split $tab -- $entry)
            if test "$parts[4]" != loopback
                continue
            end
            echo "Port $port is already in use: $parts[3] (pid $parts[1])"
            set found true
        end
        if $found
            return 0
        end
        return 1
    end

    if test (count $listeners) -eq 0
        # A loopback listener exists, but process details require elevated rights.
        echo "Port $port is already in use"
        return 0
    end

    # Match each listening PID against active SSH forwards so orphaned ssh
    # processes that failed to bind do not report false conflicts.
    set -l forwards (__ssh_forward_scan $port)
    for listener in $listeners
        set -l lparts (string split $tab -- $listener)
        set -l lpid $lparts[1]
        set -l lcmd $lparts[2]

        set -l matched false
        for entry in $forwards
            set -l fparts (string split $tab -- $entry)
            if test "$fparts[1]" = "$lpid"; and test "$fparts[4]" = loopback
                echo "Port $port is already in use: $fparts[3] (pid $lpid)"
                set matched true
            end
        end
        if not $matched
            if test -n "$lcmd"
                echo "Port $port is already in use by $lcmd (pid $lpid)"
            else
                echo "Port $port is already in use (pid $lpid)"
            end
        end
    end
    return 0
end

function __ssh_forward_start
    if test (count $argv) -lt 2
        echo "_ssh_forward start: expected <host> <port1> [port2] ..." >&2
        return 1
    end

    set -l host $argv[1]
    set -l ports $argv[2..]
    __ssh_forward_validate_ports $ports; or return 1

    set -l failed false
    for port in $ports
        if set -l conflict (__ssh_forward_in_use $port)
            printf '%s\n' $conflict >&2
            set failed true
            continue
        end

        # ExitOnForwardFailure stops ssh from forking an orphaned background
        # process and returning 0 when local port binding fails.
        if ssh -f -N -o ExitOnForwardFailure=yes -L "$port:localhost:$port" -- "$host"
            echo "Forwarding localhost:$port -> $host:$port"
        else
            set failed true
        end
    end

    if $failed
        return 1
    end
    return 0
end

function __ssh_forward_stop
    __ssh_forward_validate_ports $argv; or return 1

    set -l tab \t
    # Snapshot all forwards once before killing so multi-port ssh processes and
    # duplicate port arguments do not race against process exit.
    set -l snapshot (__ssh_forward_scan)
    set -l failed false
    set -l pids_to_kill

    for port in $argv
        set -l matched false
        for entry in $snapshot
            set -l parts (string split $tab -- $entry)
            if test "$parts[2]" = "$port"
                set matched true
                if not contains -- $parts[1] $pids_to_kill
                    set -a pids_to_kill $parts[1]
                end
            end
        end
        if not $matched
            echo "No active forward on port $port" >&2
            set failed true
        end
    end

    for pid in $pids_to_kill
        set -l labels
        for entry in $snapshot
            set -l parts (string split $tab -- $entry)
            if test "$parts[1]" = "$pid"
                set -a labels $parts[3]
            end
        end

        if kill $pid 2>/dev/null
            for label in $labels
                echo "Stopped forwarding $label (pid $pid)"
            end
        else
            for label in $labels
                echo "Failed to stop $label (pid $pid)" >&2
            end
            set failed true
        end
    end

    if $failed
        return 1
    end
    return 0
end
