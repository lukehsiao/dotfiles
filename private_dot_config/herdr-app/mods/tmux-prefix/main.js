import { View, div } from "gpui-kit";
import { h_flex, v_flex } from "gpui-base";
import { checking, closeOverlay, focused, nextCommand, props, run, theme } from "herdr";

// Match tmux's default repeat-time window of 500 ms.
const REPEAT_MS = 500;

// Mirrors the prefix bindings from ~/.config/herdr/config.toml.
const BINDINGS = [
  ["h", "Split down", "pane.split", { direction: "down" }],
  ["v", "Split right", "pane.split", { direction: "right" }],
  ["x", "Close pane", "pane.close"],
  ["z", "Zoom pane", "pane.zoom"],
  ["O", "Rename pane", "pane.rename"],
  ["c", "New tab", "tab.new"],
  ["r", "Rename tab", "tab.rename"],
  ["k", "Close tab", "tab.close", { confirmed: true }],
  ["p", "Previous tab", "tab.prev", {}, true],
  ["n", "Next tab", "tab.next", {}, true],
  ["C", "New space", "space.new"],
  ["R", "Rename space", "space.rename"],
  ["K", "Close space", "space.close", { confirmed: true }],
  ["P", "Previous space", "space.prev", {}, true],
  ["N", "Next space", "space.next", {}, true],
  ["d", "Minimize window", "window.minimize"],
  ["ctrl-left", "Resize pane left", "pane.resize", { direction: "left" }, true],
  ["ctrl-down", "Resize pane down", "pane.resize", { direction: "down" }, true],
  ["ctrl-up", "Resize pane up", "pane.resize", { direction: "up" }, true],
  ["ctrl-right", "Resize pane right", "pane.resize", { direction: "right" }, true],
  ["left", "Focus left", "pane.go", { direction: "left" }, true],
  ["down", "Focus down", "pane.go", { direction: "down" }, true],
  ["up", "Focus up", "pane.go", { direction: "up" }, true],
  ["right", "Focus right", "pane.go", { direction: "right" }, true],
  ...Array.from({ length: 9 }, (_, i) => [String(i + 1), `Tab ${i + 1}`, "tab.select", { index: i + 1 }]),
];

function forwardKey(e, key) {
  if (["enter", "tab", "backspace", "left", "right", "up", "down", "space"].includes(e.key)) return e.key;
  if (key === " ") return "space";
  if (/^[A-Z]$/.test(key)) return `shift-${key.toLowerCase()}`;
  if (key.length === 1 && "abcdefghijklmnopqrstuvwxyz0123456789`\\[],=-.';/".includes(key)) return key;
  return null;
}

export default class TmuxPrefix extends View {
  init(_props, cx) {
    this.handle = cx.focus_handle();
    this.handle.focus();
    this.repeat = false;
    this.generation = 0;
    this.all = false;
    // The mod-specific key binding beats the global opener while this popup is open.
    if (!checking()) {
      cx.spawn(async () => {
        for (;;) {
          await nextCommand();
          this.sendPrefix();
        }
      });
    }
  }

  dismiss() {
    closeOverlay(props().overlay);
  }

  send(keys) {
    this.generation++;
    const terminal = focused()?.terminal;
    this.dismiss();
    if (terminal) run("terminal.send_key", { keys, terminal });
  }

  sendPrefix() {
    this.send("ctrl-space");
  }

  key(e, cx) {
    cx.stop_propagation();
    const m = e.modifiers;
    if (e.key === "escape") return this.dismiss();
    if (m.control && !m.alt && !m.platform && e.key === "space") return this.sendPrefix();

    const ctrlOnly = m.control && !m.alt && !m.platform && !m.shift;
    const plain = !m.control && !m.alt && !m.platform;
    let lookup = null;
    let plainKey = null;
    if (ctrlOnly && ["left", "down", "up", "right"].includes(e.key)) {
      lookup = `ctrl-${e.key}`;
    } else if (plain) {
      plainKey = e.key_char ?? (m.shift && e.key.length === 1 ? e.key.toUpperCase() : e.key);
      if (plainKey === "?") {
        this.all = !this.all;
        this.repeat = false;
        this.generation++;
        cx.notify();
        return;
      }
      lookup = plainKey;
    }

    const binding = lookup && BINDINGS.find((b) => b[0] === lookup);
    if (!binding) {
      const forwarded = this.repeat && plain && forwardKey(e, plainKey);
      if (forwarded) return this.send(forwarded);
      return this.dismiss();
    }

    const [, , command, args = {}, repeatable = false] = binding;
    if (!repeatable) this.dismiss();
    run(command, args);
    if (repeatable) {
      this.repeat = true;
      const generation = ++this.generation;
      cx.timer.after(REPEAT_MS, () => {
        if (this.generation === generation) this.dismiss();
      });
      cx.notify();
    }
  }

  render() {
    const t = theme();
    const rows = this.all
      ? BINDINGS
      : BINDINGS.filter(([key]) => !["left", "right", "up", "down"].includes(key) && !key.startsWith("ctrl-") && !/^\d$/.test(key));
    return v_flex().id("tmux-prefix").track_focus(this.handle)
      .on_key_down((e, cx) => this.key(e, cx))
      .p(14).gap(8).bg(t.popover).text_color(t.foreground).text_size(12)
      .child(h_flex().justify_between()
        .child(div().font_semibold().child(this.repeat ? `Repeat · ${REPEAT_MS} ms` : "Ctrl+Space · waiting for a key"))
        .child(div().text_color(t.muted).child("Esc cancel · ^Space send prefix")))
      .child(v_flex().h(280).min_h(0).overflow_y_scrollbar().children(rows.map(([key, label, , , repeatable]) =>
        h_flex().h(20).flex_none().items_center().gap(12)
          .child(div().w(76).text_color(t.accent).child(key))
          .child(div().flex_1().child(label))
          .child(div().text_color(t.dim).child(repeatable ? "repeat" : "")))))
      .child(div().text_color(t.muted).child("1-9 tabs · arrows focus · ctrl+arrows resize · ? all bindings"));
  }
}
