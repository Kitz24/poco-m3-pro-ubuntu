"""Voice Mode for the POCO: a second chance. Newelle 1.6 ends the session after "I didn't catch that" and leaves a dead bubble.
Here it listens again by itself (3 times in a row at most), and after any other error or a long silence a click on the bubble starts it again.
Second: one terminal instead of two for commands with sudo, see the end.
Copied into Newelle's extensions folder by /usr/lib/poco/assistant. If a new Newelle changes its insides, this switches itself off."""
from gi.repository import Gdk, GLib, Gtk
from .extensions import NewelleExtension


class PocoVoice(NewelleExtension):
    name = "Voice Mode: try again"
    id = "poco_voice"


def again(self):      # a fresh session in the same bubble and the same chat
    if self._closing or self._destroying or self.state is not vm.VoiceSessionState.ERROR: return GLib.SOURCE_REMOVE
    if self._microphone_busy(): return self._show_error(_("Microphone in use"))
    self.session = vm.VoiceSessionController(); self._cancel_event = self.session.cancel_event; self._pending_results = self.session.pending_results
    self.root_box.remove_css_class("voice-mode-error"); self._finish_voice_interaction()      # waits for the old recording to end, then listens
    return GLib.SOURCE_REMOVE


def show_error(self, message):
    if self._closing or self._destroying: return GLib.SOURCE_REMOVE
    old_show_error(self, message); session = self.session
    if message == _("I didn't catch that") and self._poco_misses < 3:
        self._poco_misses += 1; self._set_status(message, "audio-input-microphone-symbolic"); self.root_box.remove_css_class("voice-mode-error")
        GLib.timeout_add(700, lambda: again(self) if self.session is session else GLib.SOURCE_REMOVE)
        return GLib.SOURCE_REMOVE
    self._poco_misses = 0

    def hint():      # first the reason, then what to do
        if self.session is session and self.state is vm.VoiceSessionState.ERROR:
            self._set_status("Click to talk again", "audio-input-microphone-symbolic"); self.pill.set_tooltip_text(message)
        return GLib.SOURCE_REMOVE
    GLib.timeout_add(2000, hint)
    return GLib.SOURCE_REMOVE


def set_state(self, state):
    if state is vm.VoiceSessionState.RUNNING: self._poco_misses = 0      # understood
    r = old_set_state(self, state)
    if state is vm.VoiceSessionState.LISTENING and self._poco_misses and self.state is state: self._set_status("Say it again, please", "audio-input-microphone-symbolic")
    return r


def build_ui(self):
    self._poco_misses = 0; old_build_ui(self)
    click = Gtk.GestureClick(); click.connect("released", lambda *a: again(self)); self.pill.add_controller(click); self.pill.set_cursor(Gdk.Cursor.new_from_name("pointer"))


try:
    from .ui import voice_mode as vm
    W = vm.VoiceModeWindow
    if not hasattr(W, "_poco_misses"):
        old_show_error, old_set_state, old_build_ui = W._show_error, W._set_state, W._build_ui
        W._finish_voice_interaction, W._microphone_busy, W._set_status, vm.VoiceSessionController      # all still there?
        W._poco_misses = 0; W._show_error, W._set_state, W._build_ui = show_error, set_state, build_ui
except Exception as e:
    print("poco_voice: not active,", e)

# Newelle opens a terminal of its own for every command with "sudo". /usr/lib/poco/show already has a window where the user types the password.
try:
    from .ui.widgets.copybox import CopyBox
    if not hasattr(CopyBox, "_poco_needs_terminal"):
        CopyBox._poco_needs_terminal = CopyBox._needs_terminal
        CopyBox._needs_terminal = lambda self, command: not command.strip().startswith("/usr/lib/poco/show ") and CopyBox._poco_needs_terminal(self, command)
except Exception as e:
    print("poco_voice: second terminal stays,", e)
