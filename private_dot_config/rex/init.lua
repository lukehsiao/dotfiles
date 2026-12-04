-- Rex keymap migrated from Herdr and Ghostty.
-- ctrl+space is the Herdr prefix and starts most sequences here.

-- These actions close through the server, not the app.
-- Thus the app does not ask for confirmation.
-- "undoable" lets the Undo Close action restore what was closed.
local function check(_, err)
  if err ~= nil then error(err, 0) end
end

rex.action{
  name = "close_pane_now",
  title = "Close Pane Without Confirmation",
  run = function(ctx)
    check(rex.call("block.close", {
      session_id = ctx.session_id, block_id = ctx.block_id, undoable = true,
    }))
  end,
}

rex.action{
  name = "close_tab_now",
  title = "Close Tab Without Confirmation",
  run = function(ctx)
    check(rex.call("session.close_window", {
      session_id = ctx.session_id, undoable = true,
    }))
  end,
}

rex.action{
  name = "close_session_now",
  title = "Close Session Without Confirmation",
  run = function(ctx)
    check(rex.call("session.destroy", {
      session_id = ctx.session_id, undoable = true,
    }))
  end,
}

-- Let a program still receive the prefix key when it is pressed twice.
rex.bind("ctrl+space>ctrl+space", "pane.send_key", { key = "ctrl+space" })

rex.bind("ctrl+space>q", "client.config.reload")

rex.bind("ctrl+space>h", "pane.split", { direction = "down" })
rex.bind("alt+enter", "pane.split", { direction = "down" })
rex.bind("ctrl+space>v", "pane.split", { direction = "right" })
rex.bind("alt+shift+enter", "pane.split", { direction = "right" })
rex.bind("ctrl+space>x", "close_pane_now")
rex.bind("alt+esc", "close_pane_now")
rex.bind("ctrl+space>z", "pane.zoom")

rex.bind("ctrl+alt+left", "pane.focus", { direction = "left" })
rex.bind("ctrl+alt+down", "pane.focus", { direction = "down" })
rex.bind("ctrl+alt+up", "pane.focus", { direction = "up" })
rex.bind("ctrl+alt+right", "pane.focus", { direction = "right" })

rex.bind("ctrl+alt+shift+left", "pane.resize", { direction = "left" })
rex.bind("ctrl+alt+shift+down", "pane.resize", { direction = "down" })
rex.bind("ctrl+alt+shift+up", "pane.resize", { direction = "up" })
rex.bind("ctrl+alt+shift+right", "pane.resize", { direction = "right" })

rex.bind("ctrl+space>shift+o", "pane.rename")

rex.bind("ctrl+space>c", "client.tab.new")
rex.bind("ctrl+space>r", "client.tab.rename")
rex.bind("ctrl+space>k", "close_tab_now")

rex.bind("ctrl+space>1", "client.tab.goto", { index = 1 })
rex.bind("ctrl+space>2", "client.tab.goto", { index = 2 })
rex.bind("ctrl+space>3", "client.tab.goto", { index = 3 })
rex.bind("ctrl+space>4", "client.tab.goto", { index = 4 })
rex.bind("ctrl+space>5", "client.tab.goto", { index = 5 })
rex.bind("ctrl+space>6", "client.tab.goto", { index = 6 })
rex.bind("ctrl+space>7", "client.tab.goto", { index = 7 })
rex.bind("ctrl+space>8", "client.tab.goto", { index = 8 })
rex.bind("ctrl+space>9", "client.tab.goto", { index = 9 })

rex.bind("alt+1", "client.tab.goto", { index = 1 })
rex.bind("alt+2", "client.tab.goto", { index = 2 })
rex.bind("alt+3", "client.tab.goto", { index = 3 })
rex.bind("alt+4", "client.tab.goto", { index = 4 })
rex.bind("alt+5", "client.tab.goto", { index = 5 })
rex.bind("alt+6", "client.tab.goto", { index = 6 })
rex.bind("alt+7", "client.tab.goto", { index = 7 })
rex.bind("alt+8", "client.tab.goto", { index = 8 })
rex.bind("alt+9", "client.tab.goto", { index = 9 })

rex.bind("ctrl+space>p", "client.tab.previous")
rex.bind("alt+left", "client.tab.previous")
rex.bind("ctrl+space>n", "client.tab.next")
rex.bind("alt+right", "client.tab.next")

rex.bind("alt+shift+left", "client.tab.move", { direction = "backward" })
rex.bind("alt+shift+right", "client.tab.move", { direction = "forward" })

rex.bind("ctrl+space>shift+c", "session.new")
rex.bind("ctrl+space>shift+r", "session.rename")
rex.bind("ctrl+space>shift+k", "close_session_now")
rex.bind("ctrl+space>shift+p", "session.previous")
rex.bind("alt+up", "session.previous")
rex.bind("ctrl+space>shift+n", "session.next")
rex.bind("alt+down", "session.next")

-- Resize from one exclusive mode, entered with ctrl+space>ctrl+<arrow>.
rex.mode("resize", { exclusive = true })
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/escape", "client.mode.exit")
rex.bind("ctrl+space>ctrl+left", "client.mode.enter", { name = "resize" })
rex.bind("ctrl+space>ctrl+down", "client.mode.enter", { name = "resize" })
rex.bind("ctrl+space>ctrl+up", "client.mode.enter", { name = "resize" })
rex.bind("ctrl+space>ctrl+right", "client.mode.enter", { name = "resize" })
rex.bind("resize/left", "pane.resize", { direction = "left" })
rex.bind("resize/down", "pane.resize", { direction = "down" })
rex.bind("resize/up", "pane.resize", { direction = "up" })
rex.bind("resize/right", "pane.resize", { direction = "right" })

-- Ghostty.
rex.bind("shift+insert", "pane.paste")
rex.bind("ctrl+insert", "pane.copy")

-- Rex follows fixterms like Ghostty. With the kitty keyboard protocol on, it
-- sends Ctrl+[ as CSI 91;5u, and helix does not read that as Esc. Send a real
-- Escape key instead. Rex then encodes it for the active mode: CSI 27u under
-- the kitty protocol, and a bare 0x1b otherwise.
rex.bind("ctrl+[BracketLeft]", "pane.send_key", { key = "escape" })
