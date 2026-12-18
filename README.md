<h1 align="center">
    ⚙️<br>
    Luke's Dotfiles
</h1>
<div align="center">
    <strong>Personal configs for my computers.</strong>
</div>
<br>
<div align="center">
  <a href="https://github.com/lukehsiao/dotfiles/blob/main/LICENSE.md">
    <img src="https://img.shields.io/badge/license-Blue--Oak--1.0.0-blue" alt="License">
  </a>
</div>
<br>

This is my opinionated developer setup.
This is not intended for general use; many things are hardcoded for me, specifically.

Dotfiles are managed with [`chezmoi`](https://github.com/twpayne/chezmoi).
On first run, `chezmoi init` prompts for a `distro` choice (`omarchy`, `macos`, or `ubuntu`) that gates platform-specific files and templates.
`ubuntu` is the headless variant. It follows the macOS side of every template and gets its tools from mise, so a shared machine stays uncluttered.

## Omarchy (Arch Linux)
Install from a fresh [Omarchy](https://omarchy.org/) setup:

```
# Make an SSH key and add to GitHub
ssh-keygen -t ed25519 -C "$(whoami)@$(hostname)"

# Grab prereqs
omarchy pkg add \
    age-plugin-yubikey \
    chezmoi \
    just \
    pcsclite \
    pcsc-tools \
    rage-encryption \
    yubikey-manager
sudo systemctl enable pcscd
sudo systemctl start pcscd

git clone git@github.com:lukehsiao/passage.git ~/.passage/store
age-plugin-yubikey --identity --slot 2 >> $HOME/.passage/identities
chezmoi init git@github.com:lukehsiao/dotfiles.git
# Awkwardly requires bootstrapping from a configured computer for passphrase...
chezmoi apply

just install-core

atuin login

# [optional] set up display-switch
just setup-display-switch
```

### Printer
Note to self on printers on linux: use [IPP Everywhere](https://wiki.archlinux.org/title/CUPS).

### YubiKey over SSH
`pcscd` uses polkit to restrict smartcard access to active local sessions, which blocks `pass` and `age-plugin-yubikey` over SSH. Allow your user in `/etc/polkit-1/rules.d/50-pcscd-allow-ssh.rules` (polkit reloads it automatically):

```sh
printf '%s\n' \
    'polkit.addRule(function(action, subject) {' \
    '    if ((action.id === "org.debian.pcsc-lite.access_pcsc" ||' \
    '         action.id === "org.debian.pcsc-lite.access_card") &&' \
    '        subject.user === "lukehsiao") {' \
    '        return polkit.Result.YES;' \
    '    }' \
    '});' | sudo tee /etc/polkit-1/rules.d/50-pcscd-allow-ssh.rules >/dev/null
sudo chmod 644 /etc/polkit-1/rules.d/50-pcscd-allow-ssh.rules
```

## macOS
Install from a fresh macOS setup:

```
# Install brew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Make an SSH key and add to GitHub
ssh-keygen -t ed25519 -C "$(whoami)@$(hostname)"

# Grab prereqs
brew install \
    age-plugin-yubikey \
    chezmoi \
    just \
    rage
git clone git@github.com:lukehsiao/passage.git ~/.passage/store
age-plugin-yubikey --identity --slot 2 >> $HOME/.passage/identities
chezmoi init git@github.com:lukehsiao/dotfiles.git
# Awkwardly requires bootstrapping from a configured computer for passphrase...
chezmoi apply

just install-core

atuin login

# [optional] set up display-switch
just setup-display-switch

# copy fonts from ~/.local/share/fonts to FontBook

# Fix Flameshot permissions in settings

# Install Inkscape manually

# Install Slack manually

# Install OBS manually, set up scenes and audio filters

# Configure keyboard shortcut CapsLock -> Ctrl

# Configure Audio to use USB Audio Interface

# Configure dock to auto-hide

# Configure workspaces to not change position ("Automatically rearrange Spaces based on most recent use")

# Remove "Quick Note" hot corner

# Remove 1password keyboard shortcuts (collide with Slack's)

# Install MOTU-M2 drivers for MacOS

# Enable Slack/Chrome/Ghostty notifications in MacOS settings
```

## Ubuntu (headless server)
Install on a shared Ubuntu box that is only ever reached over SSH:

```
# Make an SSH key and add to GitHub
ssh-keygen -t ed25519 -C "$(whoami)@$(hostname)"

# Grab prereqs. mise installs into ~/.local, so none of this needs root.
# conf.d/ubuntu.toml keeps these three after the apply overwrites the config
# `mise use -g` writes. The installer only wires up fish, so bash needs the
# shims by hand.
curl https://mise.run | sh
~/.local/bin/mise use -g chezmoi just github:str4d/rage
eval "$(~/.local/bin/mise activate bash --shims)"

chezmoi init git@github.com:lukehsiao/dotfiles.git
# Awkwardly requires bootstrapping from a configured computer for passphrase...
chezmoi apply

just install-core  # needs the sudo password, and switches the login shell to fish

atuin login

# Log out and back in for fish to become the login shell
```

There is no yubikey on a remote server, so `pass`/`passage` and anything else behind `age-plugin-yubikey` will not work there.

## Licensing

Original content in this repository is licensed under the [Blue Oak Model License 1.0.0](LICENSE.md).
Vendored third-party content is not covered by that license; it retains its upstream license, and where that license requires it, a copy of the license text lives in the vendored directory or under `LICENSES/`.

| Path | Upstream | License |
| --- | --- | --- |
| `dot_agents/skills/37signals-way/` | [wondelai/skills](https://github.com/wondelai/skills) | [MIT](dot_agents/skills/37signals-way/LICENSE) |
| `dot_agents/skills/code-review/`, `codebase-design/`, `diagnosing-bugs/`, `domain-modeling/`, `grill-me/`, `grill-with-docs/`, `grilling/`, `handoff/`, `implement/`, `implement-spec/`, `improve-codebase-architecture/`, `pr/`, `research/`, `retro/`, `setup-matt-pocock-skills/`, `tdd/`, `teach/`, `to-questionnaire/`, `to-spec/`, `to-tickets/`, `wait-what/`, `wizard/`, `writing-for-agents/` | [mattpocock/skills](https://github.com/mattpocock/skills) at `349eb10`, with local modifications: `tdd/` and `to-spec/` point to `hegel` for property tests; `tdd/` drops `mocking.md` and adapts the mock-drift anti-pattern to `nullables` embedded stubs, and `codebase-design/`, `diagnosing-bugs/`, `to-spec/`, and `improve-codebase-architecture/` use `nullables` in place of mocks and in-memory adapters; `code-review/` applies `codebase-design` deep-module checks and `review-rust` to Rust diffs | [MIT](LICENSES/mattpocock-skills-MIT.txt) |
| `dot_agents/skills/hegel/`, `dot_agents/skills/hegel-review/` | [hegeldev/hegel-skill](https://github.com/hegeldev/hegel-skill) | MIT |
| `dot_agents/skills/hunk-review/` | [modem-dev/hunk](https://github.com/modem-dev/hunk) at `0.26.0` | [MIT](dot_agents/skills/hunk-review/LICENSE) |
| `dot_agents/skills/nullables/` | [lexler/skill-factory](https://github.com/lexler/skill-factory), with local modifications noted in its [credits.md](dot_agents/skills/nullables/credits.md) | Apache-2.0 |
| `dot_agents/skills/review-rust/` | [corrode/skills](https://github.com/corrode/skills), with a local "When writing Rust" section so it also triggers while writing code | None stated |
| `dot_agents/skills/writing-documentation-with-diataxis/` | [sammcj/agentic-coding](https://github.com/sammcj/agentic-coding) | Apache-2.0 |
| `dot_local/bin/executable_edit-patch` | [Jujutsu Patch Edit by Katalin Rebhan](https://www.knifepoint.net/~kat/kb-jj-patchedit.html) | [MIT](LICENSES/edit-patch-MIT.txt) per SPDX header |
| `dot_local/bin/executable_pass.tmpl` (the `passage` script) and `private_dot_config/private_fish/completions/pass.fish` | [FiloSottile/passage](https://github.com/FiloSottile/passage), a fork of [password-store](https://git.zx2c4.com/password-store/) whose original copyright headers it preserves | [GPL-2.0-or-later](LICENSES/passage-GPL-2.0.txt) per file headers |
| `private_dot_config/ghostty/shaders/cursor_warp.glsl` | [sahaj-b/ghostty-cursor-shaders](https://github.com/sahaj-b/ghostty-cursor-shaders) | [MIT](LICENSES/ghostty-cursor-shaders-MIT.txt) |
| `dot_local/bin/executable_hypr-brightness`, `private_dot_config/fastfetch/config.jsonc.tmpl`, `private_dot_config/hypr/`, `private_dot_config/omarchy/themed/`, `private_dot_config/herdr/config.toml`, `private_dot_config/tmux/tmux.conf.tmpl`, and the `dip`/`fip`/`lip` and `hdl`/`hds`/`hdlm`/`hsl`/`rdl`/`rds`/`rdlm`/`rsl`/`tdl`/`tds`/`tdlm`/`tsl` fish functions (derived from Omarchy defaults) | [omacom/omarchy](https://github.com/omacom/omarchy) | [MIT](LICENSES/omarchy-MIT.txt) |
