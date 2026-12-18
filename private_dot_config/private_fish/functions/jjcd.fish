function jjcd --description "Change to a jj workspace root directory"
    if test (count $argv) -gt 1
        echo "Usage: jjcd [workspace]" >&2
        return 1
    end

    set -l dir
    if test (count $argv) -eq 1
        if contains -- $argv[1] -h --help
            echo "Usage: jjcd [workspace]"
            return 0
        end
        set dir (jj --ignore-working-copy --no-pager workspace root --name $argv[1])
        or return $status
    else
        set dir (jj --ignore-working-copy --no-pager workspace root)
        or return $status
    end

    cd $dir
end
