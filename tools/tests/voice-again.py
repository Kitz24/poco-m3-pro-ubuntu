# Tests share/poco/newelle/poco_voice.py with the real Voice Mode window, a fake microphone and fake recognition. Started by voice-again.sh, inside Newelle's Flatpak.
import gettext, os, sys, time, types, warnings; warnings.simplefilter('ignore')
from unittest.mock import MagicMock
sys.path.insert(1, '/app/share/newelle'); gettext.install('newelle', '/app/share/locale')
import gi; gi.require_version('Gtk', '4.0'); gi.require_version('Adw', '1')
from gi.repository import Adw, Gio, GLib
Gio.Resource.load('/app/share/newelle/newelle.gresource')._register()
from newelle.ui import voice_mode as vm
from newelle.extensions import ExtensionLoader
settings = Gio.Settings.new('io.github.qwersyk.Newelle'); W = vm.VoiceModeWindow; T = time.monotonic()
if os.environ.get('WITH') == '1':
    l = ExtensionLoader(os.environ['XDG_CONFIG_HOME']+'/extensions', pip_path='/tmp', extension_cache='/tmp', settings=settings); l.load_extensions(); print('loaded:', [e.id for e in l.extensions])
heard = [None, None, 'hello', None, None, None, None]; speech = [1, 1, 1, 0, 1, 1, 1, 1, 0]; W.START_TIMEOUT_SECONDS = 2.0      # what is recognised | is somebody talking, per recording
class Vad:
    def __init__(self, *a): self.n = 0; self.talk = speech.pop(0) if speech else 0; print(f'{time.monotonic()-T:5.1f}  [microphone open, {"talking" if self.talk else "silence"}]', flush=True)
    def process_chunk(self, d): self.n += 1; return (True, self.n == 10, False) if self.talk and self.n < 25 else (False, False, bool(self.talk and self.n == 25))
vm.VoiceActivityDetector = Vad
stream = types.SimpleNamespace(read=lambda n, **k: time.sleep(n/16000) or bytes(2*n), stop_stream=lambda: None, close=lambda: None)
vm.pyaudio.PyAudio = lambda: types.SimpleNamespace(open=lambda **k: stream, terminate=lambda: None)
c = MagicMock(); c.settings = settings; c.cache_dir = '/tmp'; c.workspaces = {'a': 1}; c.active_workspace_id = 'a'; c.chats = {0: {}}; c.get_voice_chat = lambda *a: 0; c.handlers.tts = None
c.handlers.stt.recognize_file = lambda p: heard.pop(0) if heard else None
W._submit_to_running_chat = lambda self, text, **k: print(f'{time.monotonic()-T:5.1f}  [understood: {text}]', flush=True) or True
old = W._set_status
def status(self, text, *a, **k): print(f'{time.monotonic()-T:5.1f}  {text}', flush=True); old(self, text, *a, **k)
W._set_status = status
class App(Adw.Application):
    main_windows = []
    def do_activate(self): self.w = W(self, types.SimpleNamespace(controller=c, get_mapped=lambda: False)); self.w.present(); GLib.idle_add(self.w.start); GLib.timeout_add(int(os.environ.get('SECS', 26))*1000, self.end)
    def end(self): self.w.cancel(); GLib.timeout_add(800, lambda: (print('closed', flush=True), os._exit(0)))
App(application_id='in.poco.VoiceTest', flags=Gio.ApplicationFlags.NON_UNIQUE).run([])
