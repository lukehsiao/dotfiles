# Environment Variables
# Agent the layout functions (hdl, tdl, and friends) launch when none is given
# and omarchy-agent is absent, so macOS and devcontainers get a default too.
# A plain global rather than an export: nothing outside fish reads it, and an
# exported name invites collisions like the AI_AGENT that agent harnesses
# export into their subprocesses.
set -g default_agent claude
if test (uname) = Darwin
    set -gx BAT_THEME "Catppuccin Mocha"
else
    set -gx BAT_THEME ansi
end
set -gx COLORTERM 24bit
if type -q helix
    set -gx EDITOR helix
    alias hx="helix"
else
    set -gx EDITOR hx
end
set -gx FZF_DEFAULT_COMMAND 'fd --type f --hidden --follow --exclude .git'
set -gx FZF_CTRL_T_COMMAND "$FZF_DEFAULT_COMMAND"
set -gx GRAB_HOME ~/Work
if test -f ~/.openai-api-key
    set -gx OPENAI_API_KEY (cat ~/.openai-api-key)
end
set -gx PASSAGE_AGE rage
# Force curses pinentry over SSH so rage does not open a desktop dialog when
# Wayland or X11 variables linger in an attached multiplexer session. Keep the
# default locally so TUI apps like aerc do not clash with pinentry-curses.
if set -q SSH_CONNECTION; and type -q pinentry-curses
    set -gx PINENTRY_PROGRAM (command -s pinentry-curses)
end
set -gx ZSTD_CLEVEL 19
if test (uname) = Darwin
    set -gx ZSTD_NBTHREADS (math (sysctl -n hw.logicalcpu) / 2)
else
    set -gx ZSTD_NBTHREADS (math (nproc) / 2)
end
if test -f ~/.github_token
    set -gx GITHUB_TOKEN (cat ~/.github_token)
end
set -gx XDG_CONFIG_HOME $HOME/.config

# clear fish greeting
set -g fish_greeting

# Non-interactive fish skips `mise activate` below and does not read
# /etc/profile.d. Mirror Omarchy's env-bootstrap PATH order: agent account
# dispatchers first, then user binaries, then mise shims ahead of system
# directories. `--path` updates PATH directly instead of universal
# `fish_user_paths`.
fish_add_path --move --path $HOME/.local/share/mise/shims
fish_add_path --move --path $HOME/.poetry/bin
fish_add_path --move --path $HOME/.cargo/bin
fish_add_path --move --path $HOME/.local/bin
fish_add_path --move --path $HOME/.local/state/omarchy/agent-accounts/bin

# Configurations
if status --is-interactive
    if tty -s
        set -gx GPG_TTY (tty)
    end

    if test (uname) = Darwin
        ssh-add --apple-load-keychain 2>/dev/null
    end

    if type -q fzf; and fzf --fish &>/dev/null
        fzf --fish | source
    end
    starship init fish | source
    zoxide init --cmd cd fish | source
    mise activate fish | source

    # Keep Omarchy's agent account dispatchers ahead of mise tool paths on
    # every `mise hook-env` update, mirroring Omarchy's bash init.
    function _omarchy_prioritize_agent_accounts --on-variable PATH
        set -l dir $HOME/.local/state/omarchy/agent-accounts/bin
        if test -d $dir; and test "$PATH[1]" != "$dir"
            fish_add_path --move --path $dir
        end
    end
    _omarchy_prioritize_agent_accounts

    set -gx ATUIN_NOBIND true
    atuin init fish | source

    # bind to ctrl-r in normal and insert mode, add any other bindings you want here too
    bind \cr _atuin_search
    bind -M insert \cr _atuin_search

    bind \cE edit_command_buffer
end

# Aliases
function ea
    $EDITOR ~/.config/fish/config.fish
    source ~/.config/fish/config.fish && echo "aliases sourced --ok."
end

function chezmoi-cd
    cd (chezmoi source-path)
end

alias bcp="rsync -avzuhP"
alias cat="bat"
alias df="df -h"
if type -q gping
    alias ping="gping"
end
alias rg="rg -S"
if type -q gsort
    alias sort="gsort"
end
alias mup="MISE_MINIMUM_RELEASE_AGE=0 mise up"
alias vi="nvim"
alias vim="nvim"

alias t="tmux attach || tmux new -s Work"
alias h="herdr"
alias i="tdl"

alias ls="eza -lh --group-directories-first --icons=auto"
alias lsa="ls -a"
alias lt="eza --tree --level=2 --long --icons --git"
alias lta="lt -a"
