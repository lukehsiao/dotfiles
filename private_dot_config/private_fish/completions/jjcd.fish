complete -c jjcd -f
complete -c jjcd -n 'test (count (commandline -opc)) -eq 1' -a '(jj --ignore-working-copy --no-pager --color=never workspace list -T \'name ++ "\t" ++ root ++ "\n"\' 2>/dev/null)'
