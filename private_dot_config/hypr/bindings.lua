-- Personal keybinding overrides, loaded after Omarchy's defaults.
-- See current bindings and descriptions: omarchy menu keybindings --print

-- Drop preinstalled app/webapp bindings for apps I don't use.
hl.unbind("SUPER + SHIFT + D") -- Docker
hl.unbind("SUPER + SHIFT + SLASH") -- 1Password
hl.unbind("SUPER + SHIFT + X") -- X
hl.unbind("SUPER + SHIFT + ALT + X") -- X Post
hl.unbind("SUPER + SHIFT + ALT + G") -- WhatsApp
hl.unbind("SUPER + SHIFT + CTRL + G") -- Google Messages
hl.unbind("SUPER + SHIFT + ALT + E") -- HEY new email
hl.unbind("SUPER + SHIFT + S") -- Google Maps

-- Point the AI, calendar, email, and activity keys at my tools instead of
-- the Omarchy defaults (ChatGPT, Grok, HEY, btop).
o.rebind("SUPER + SHIFT + A", "Claude", { webapp = "https://claude.ai/new" })
o.rebind("SUPER + SHIFT + ALT + A", "Gemini", { webapp = "https://gemini.google.com/app" })
o.rebind("SUPER + SHIFT + C", "Calendar", { webapp = "https://calendar.google.com" })
o.rebind("SUPER + SHIFT + E", "Email", { tui = "aerc" })
o.rebind("SUPER + SHIFT + T", "Activity", { tui = "btm" })

-- Launch or focus the Herdr desktop app instead of Omarchy's herdr TUI wrapper.
o.rebind("SUPER + CTRL + RETURN", "Herdr", { launch = "herdr-app", focus = "^herdr-app$" })

-- Cache and coalesce DDC brightness updates instead of running getvcp and
-- dropping overlapping repeats on every keypress.
o.rebind("XF86MonBrightnessUp", "Brightness up", "$HOME/.local/bin/hypr-brightness +5%", { locked = true, repeating = true })
o.rebind("XF86MonBrightnessDown", "Brightness down", "$HOME/.local/bin/hypr-brightness 5%-", { locked = true, repeating = true })
o.rebind("SHIFT + XF86MonBrightnessUp", "Brightness maximum", "$HOME/.local/bin/hypr-brightness 100%", { locked = true, repeating = true })
o.rebind("SHIFT + XF86MonBrightnessDown", "Brightness minimum", "$HOME/.local/bin/hypr-brightness 1%", { locked = true, repeating = true })
o.rebind("ALT + XF86MonBrightnessUp", "Brightness up precise", "$HOME/.local/bin/hypr-brightness +1%", { locked = true, repeating = true })
o.rebind("ALT + XF86MonBrightnessDown", "Brightness down precise", "$HOME/.local/bin/hypr-brightness 1%-", { locked = true, repeating = true })

-- flea --default: begin. Written by `flea --default`; `flea --default off` removes the block whole.
hl.unbind("SUPER + SHIFT + F")
o.bind("SUPER + SHIFT + F", "File manager", { launch = 'flea --gui' })
hl.unbind("SUPER + ALT + SHIFT + F")
o.bind("SUPER + ALT + SHIFT + F", "File manager (cwd)", { launch = 'flea --gui "$(omarchy-cmd-terminal-cwd)"' })
-- flea --default: end.

-- flea --picker: begin. Written by `flea --picker`; `flea --picker off` removes the block whole.
o.window("com.thisisgm.flea.picker", { tag = "+floating-window" })
-- flea --picker: end.
