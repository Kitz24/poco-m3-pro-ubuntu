# Continue the work

State on 2026-12-25: Ubuntu is installed and usable. Image 4 (`test4-flash.img`, sha256 `bdf8a742...`) is in `boot_a`.
What is on the phone but not in the image build: [PHONE-STATE.md](PHONE-STATE.md).
The approved scope is in [REQUIREMENTS.md](../REQUIREMENTS.md); the detailed diary is [NOTES.md](../NOTES.md).

## Working rules
1. Never write the partitions listed in [HARDWARE.md](HARDWARE.md).
2. Tell the owner before every flash of `boot_a` and before erasing anything.
3. Test a new kernel in the emulator first, then watch the phone past **35 seconds** with the power driver loaded.
4. Run `python3 tools/check-private.py` before every commit (`tools/poco commit` does it).
5. Never read `/sys/kernel/debug` (`clk_summary`, `gpio`, `pinctrl`) on the running phone: the charging chip stopped answering until a restart.
6. Never stop or restart `poco-vnc-desktop` without asking: it is the TV desktop itself and closes every program there.
7. The battery's own charging current stays at 0.5 A until Linux can read the battery temperature.
8. Changed something on the phone by hand? Add it to [PHONE-STATE.md](PHONE-STATE.md).

## Next: check in Ubuntu
- [x] Wi-Fi reconnects after a restart; SSH; Docker with a web server and limits; a snap; speaker
- [ ] 5 GHz Wi-Fi; volume buttons inside Phosh; Bluetooth audio
- Images are never published: they contain firmware that is not ours (`tools/get-firmware.sh`, README)
- [ ] Brightness slider; power button lock; rotation on all four sides and its lock switch
- [ ] Full power-off (the driver registers, never tried)
- [ ] Fast charging with a wall charger (needs the battery temperature first; input is 1 A since 2026-12-26)
  - **The 1 A from the cable is our own cap, not the hardware's** (phone sold with 18 W). It is set in two places: the driver (`patches/0002-charger-input-limit.patch`) and `usr/lib/poco/charge-limit`; change both. The 0.5 A into the battery is a separate limit.
  - Measured 2026-12-26, two hours of game + TV stream: 1 A just keeps the battery level (-21 mA on average), chip 76-79 C.
  - Order: battery temperature with automatic cut-off, then a higher input limit (charger type reads "Unknown", so weak chargers are not recognised), then 9 V.
- [ ] Idea: stop charging at 60-80 %, the phone is always plugged in (needs a driver change)

## Next boot image (one flash)
Already on the `kernel` branch: the storage "hid" fix. Still to do:
- [ ] `ldo_vemc_1` always on: add it to `keep_on` in `build/make-power-dts.py`
- [ ] rotation matrix to identity in the same file (the udev rule covers it until then)
- [ ] **lock the rescue system**: `build/init` gives a root shell without a password on USB when Ubuntu is missing. Remove it or ask for a password
- [ ] flashlight: `mt6360-led` fails with "No child node"; it needs entries in the device tree (`camellia/camellia/camellia-torch.dts` is a start)

## Later
- **GPU**: one job timeout without a fault remains (memory was short at the time). The A22 project raises the 500 ms job limit to 2 s (its patch 0136); that is only the panfrost module, no flash. Speeds above 700 MHz stay out, see PROBLEMS-SOLVED.
- **GPU speed-up on touch** is done in user space (`screen-watch`); a kernel-side fix would be faster `schedutil` ramp-up or a display driver that does not copy every frame.
- **Sleep**: `CONFIG_PM_SLEEP` is off on purpose, so standby drains the battery. Needs suspend tests for every driver.
- **USB adapters**: the port is fixed to device mode. Needs role switching and 5 V output from the MT6360.
- **90 Hz**: `camellia/camellia/camellia-refresh-90hz.dts` in the base project.
- **Rear camera, headphones, vibration, automatic brightness**: untested here; the base project has a camera folder.

## Mobile network (separate project)
The A22 project has data, VoLTE and SMS working on the same chip (`a22x/modem/README.md`), but its kernel module is not published.
Options: wait for it, or port Xiaomi's own GPL driver (`drivers/misc/mediatek/eccci` in the 4.14 kernel).
It also needs Xiaomi-specific modem files, call audio and SIM setup. Never write `md1img` or the `nv*` partitions.

## Tools
| Tool | Use |
|---|---|
| **`tools/poco`** | the normal way to work since 2026-12-26: root, user and TV desktop commands, compare and install files, screenshot, chats, commit, push. Without arguments it prints its list |
| `tools/newelle-chats.py` | what the TV assistant was asked and did (`tools/poco chats 3`) |
| `build/ucmd.py 'cmd' [secs]` | root command on installed Ubuntu over USB; password in `$POCO_PIN` |
| `build/pssh 'cmd'`, `build/shot-wifi.sh out.png` | the same over Wi-Fi |
| `build/make-gpu-overlay.sh out.ko` | rebuild only the graphics speeds and voltages, no flash |
| `build/make-mt6359-codec.sh out.ko` | rebuild only the sound chip driver, no flash |
| `tools/tests/mic-probe.py 1 3 5` | which microphone input hears a beep, for each `mic_type`; run as root on the phone, keeps no recording |
| `tools/tests/{drag-bench,ui-stress}.py`, `gpu-bench.sh` | smoothness and freeze tests |
| `tools/tests/ufs-guard.py` | restarts the phone at the first storage error; run it during any voltage or clock experiment |
| `tools/tests/vnc-check.py` | logs in over VNC and saves a picture |
| `build/shot.sh out.png` | screenshot of the phone, also of the login screen; same `$POCO_PIN` |
| `tools/tests/tap.py x y ...` | taps the screen, run as root on the phone |
| `build/pcmd.py`, `build/ppush.py` | command and file transfer for the RAM system only |
| `tools/tests/tog.py`, `heat2.py`, `watch.sh`, `run.py` | speed-change stress, heat test, voltage watch, long-running capture |

## Open after 2026-12-26

- Offered, waiting for the owner's answer: a "Play on TV" button (Google Cast), no password for installs from the Ubuntu store.
- Full-screen video over VNC reaches the TV at about 12 pictures/s (1280x720) or 17 (960x540); the TV's VNC app is the limit.
- Bluetooth starts switched off (`radio-start`, 2026-12-26; searching slows down Wi-Fi and video). Not yet seen after a real restart.
- TV sound: not yet tested after a restart of the phone. Bluetooth sound from the phone: never tested.
- Owner to try: brightness slider, power and volume buttons, sideways rotation, power-off.
- 5 GHz Wi-Fi: no such network at the owner's place yet.
- Next boot image: UFS hid fix, `ldo_vemc_1` always on, mount matrix, backlight link, flashlight, rescue shell locked.
- Microphone (2026-12-26): main one is AIN0, a second weaker one is AIN3 (not used yet, would allow noise cancelling). A headset microphone is untested. Voice in a real app: owner to try.
- After restarting PipeWire by hand, sound can take about 75 s to come back: PipeWire and xdg-desktop-portal wait for each other. Does not happen at startup.
- SSH takes the password from anywhere. If the phone ever gets a public address or a port forward, choose a long password first.
- AI assistant: Newelle (Flathub) with Google Gemini, button in the TV desktop's top bar. `/usr/lib/poco/assistant-setup` (root) installs it and lets it run commands on the phone; `/usr/lib/poco/assistant` applies our settings once and starts Voice Mode. Rules: see auto mode below, `rm -rf` and disk formatting are blocked. Not part of the image (2 GB), run the setup script after installing. The owner enters the Google key in the app; it is stored in `~/.var/app/io.github.qwersyk.Newelle/`, never copy that folder into the repo.
- The assistant's knowledge of this computer is `~/AGENTS.md` (master: `/usr/share/poco/AGENTS.md`), read before every answer and sent to Google, so no secrets in it. Its commands run through `/usr/lib/poco/show 'COMMAND'`: a terminal window the user watches, the output goes back to the assistant, `sudo` passwords are typed there.
- Windows: the chat opens on the left half, `show` puts the terminal on the right and gives the cursor back to the chat (for `sudo` it stays in the terminal). In voice mode the terminal is centred. Newelle loses the typing cursor when it is squeezed below about 900 pixels, that is why it starts narrow.
- Auto mode (2026-12-26): Newelle has only pattern rules, no AI classifier. `/usr/lib/poco/assistant` holds them: private files ask, a list of harmless commands runs, a list of risky ones asks (deleting, sudo, installing, downloading, scripts, hidden files, Wi-Fi changes), everything else runs, but only inside the visible terminal (`show`). `show` keeps overwritten files as `NAME.~1~` and turns pagers off. Test after every change: `tools/tests/assistant-rules.py` (497 commands).
- Self repair: `/usr/lib/poco/doctor [sound|internet|slow|desktop|errors]` checks and fixes without a password (icon "Fix problems", no AI needed). `/usr/lib/poco/remember` adds a line under "Learned" in `~/AGENTS.md`: keep that section when replacing the file.
- The small model fails at jobs with several exact steps (panel button, 2026-12-26: guessed options, then opened the settings window). Remedy: one ready command per job in `/usr/lib/poco/` (`panel-button`, `desktop-icon`), named in `AGENTS.md` and in the allow list. To see what it did, read `datachats.pkl` in Newelle's folder on the phone.
- Skill `tv-desktop` (`/usr/share/poco/skills`, copied into Newelle's own `config/skills` at every start): how XFCE is built here, loaded only when needed. `/usr/lib/poco/desktop`: `look` (window list and a picture the model reads with `read_image`; Newelle's own `take_screenshot` needs a portal that is missing), text, theme, wallpaper, dock, clock, windows, autostart, `undo`/`redo` (snapshots in `~/.local/state/poco-desktop`). Pictures go to Google and stay in Newelle's `data/screens`.
- Newelle's `ask_user` tool is off: its box in Voice Mode has no way out. Voice Mode ends with a second click on the icon in the top bar; it keeps listening and can hear other people.
- Test on the invisible desktop (`tools/tests/desktop-hidden.sh`), not by typing on the TV while the user is using it.
- Choppy YouTube, measured 2026-12-26 (`/usr/lib/poco/video-check`, also `doctor video`; no root needed): (1) YouTube picks 1080p60 by itself: decoding takes 4 cores, 10 pictures/s; at 480p 1 core, 30 pictures/s. 480p chosen by hand in Opera, a second 4K video then started at 27 pictures/s. (2) The TV's VNC app takes only 11-17 pictures/s of a 64-90 kB picture. Way around it: the cast button in the YouTube player, the TV (Google Cast, port 8009) plays by itself; not tried yet. `play WORDS` opens the first YouTube result.
- Few pictures/s alone prove nothing: lofi cartoons draw 6, the slow opening of Big Buck Bunny 14, both without any overload. `video-check` calls the phone overloaded only when the browser also needs more than 250% (1080p60: 416-433%, 480p: about 100%).
- Adverts ignore the chosen quality: an advert before a trailer needed 320-470% browser load at 10-23 pictures/s, while the film at 480p needs about 100%. `video-check` recognises an advert by its yellow progress line, waits for its end (up to 60 s) and for the page to load after `play`, and ends with one line `BOTTLENECK:`. Confirmed in the real chat on 2026-12-26: phone 29, TV 15 pictures/s = the TV's VNC app.
- **Correction, measured with `tools/tests/vnc-where.py`** (root, times every picture, 3 clean runs): phone 1 ms, Wi-Fi 31-33 ms, TV app 21-24 ms, whole round about 55 ms on average (35 in the middle, the slow ones over 120), 74 kB. So 2.4 GHz Wi-Fi is the bigger part, not the VNC app alone as written above and in NOTES. Wi-Fi power saving on/off makes no difference. The TV reports a cable connection, so only the phone's Wi-Fi counts. Not tried: 5 GHz, lower quality in the VNC app, another VNC app, cast.
- VNC logins: `RA2,RA2_256,X509Vnc,TLSVnc`. The app "pvnc" on the TV asks for X509Vnc (certificate); with only TLSVnc it failed with "TLS Handshake failed: Insufficient credentials" and then "Blacklisted" (Xvnc blocks an address after 5 failures, longer each time; a restart of `poco-vnc-desktop` clears it but closes all apps there). No user name is needed. Works from the TV since 2026-12-26.
- TV desktop without VNC password since 2026-12-26 (the user's wish): `vnc-password off` creates `~/.config/poco-vnc-open`, logins are then `X509None,TLSNone` (encrypted, IPv4 only). `vnc-password on` brings it back. A new install starts with a password. Port 5901 keeps its password.
- pvnc on the TV, measured 2026-12-26: 27 pictures/s at 43 kB a picture, but 10 at 149 kB (full-screen nature video), because it asks for a high JPEG quality. The VNC server only computes 10-20% of the time, pinning it to the fast cores brought nothing. Fix: `lib/poco/jpeg-cap.so` (source `rootfs/patches/jpeg-cap.c`) limits the quality to 60: test picture 218 -> 76 kB. Other value: number in `~/.config/poco-vnc-quality`, then restart `poco-vnc-desktop`. In `vnc-where.py` the Wi-Fi time includes compressing, and the TV app time is only valid for apps that ask after each picture (pvnc does not).
- 2026-12-26 11:12, user went back to bVNC (pvnc uninstalled), quality limit 60 active, film in full screen: 10 pictures/s of about 95 kB; per picture: phone 4 ms, compressing + Wi-Fi 35 ms, **bVNC 46 ms**. In the window 16-18/s. bVNC asks after each picture, so `vnc-where.py` is valid for it. pvnc with the limit: data rate matched all 18-29 drawn pictures (calculated, only in the window). `doctor video` loads the VNC server itself (about 60% of a core for its screen copies) and counts too few pictures with pvnc: to be fixed, `tools/tests/vnc-count.py` is the exact way. YouTube goes back to Auto (720p/1080p60) for new videos.
- Sound out of sync on the TV: the AirPlay output reports 77175 samples (1.75 s) and the browser holds the picture back by that; the picture then takes 50-100 ms more through VNC, and MirrCast's real delay is unknown. `sound-sync late|early MS` changes the reported delay live (ProcessLatency of the raop sink), `tv-volume` applies it again when the TV comes back.
- VNC closed for the network since 2026-12-26 (`vnc-access off` = `~/.config/poco-vnc-closed`, `-localhost=1`). `poco-vnc-desktop` must keep running, it is the X server Moonlight films; the "Big-screen desktop" switch in the phone's VNC app would end Moonlight too.
- On-screen keyboard comes up by itself in text fields (2026-12-26): needs `gir1.2-atspi-2.0` (without it Onboard only logs "Atspi typelib missing"), `org.onboard.auto-show enabled`, and for Opera `--force-renderer-accessibility=form-controls` (wrapper `/usr/local/bin/opera`). `keyboard-auto` (autostart) starts Onboard hidden and hides it when a window with a text field is closed, which Onboard misses. Test: `tools/tests/keyboard-auto.sh`.
- Keyboard covers windows instead of shrinking them (2026-12-26, the user's wish): `docking-shrink-workarea=false`, `reposition-method-docked='none'` (otherwise it jumps up under the typing bar).
- Newelle opened a second terminal for commands with `sudo` (`CopyBox._needs_terminal`): `poco_voice.py` turns that off for `/usr/lib/poco/show`. Active after Newelle is opened again; checked only by calling the function, not by clicking Run.
- Windows apps (2026-12-26, phone only, not in the image): Hangover 11.16 for Ubuntu 26.04 arm64 from github.com/AndreRH/hangover (4 .deb files, 2.4 GB installed), prefix `~/.wine` (2.6 GB), wine-mono 11.3.0 arm64, `FileOpenAssociations` off. `.exe` opens with `usr/lib/poco/windows-app` (Wine's own launcher does not list the type `application/vnd.microsoft.portable-executable`). Tested on a hidden display: 7-Zip (32-bit installer, x64 program, menu entry), Notepad++ x64, KeePass (.NET). Menu entries are only made with `XDG_CURRENT_DESKTOP` set. Not tested: a real double-click on the TV, sound, printing, big programs.
- Skill `windows-apps` and `/usr/lib/poco/windows status|check|stop|stop-all`: `check` starts a program, waits for its window and explains missing DLLs, wrong file types, .NET, crashes. Tests: `tools/tests/windows-check.sh` (good and broken programs, hidden display), `tools/tests/assistant-windows.py "QUESTION"` (the real Gemini model with our notes; about 5 requests a run, the free key allows few per minute, so one run at a time).
- KDE Connect (phone only): `kdeconnectd` starts in the TV desktop only (`~/.config/autostart`, `OnlyShowIn=XFCE`); no device paired yet.
- Charging (2026-12-26): the charger driver keeps the bootloader's limits (`richtek,keep-boot-config`), 0.5 A input whatever is plugged in, so the battery drained while streaming. Now only the input limit is adjustable, capped at 1 A in the driver (`patches/0002-charger-input-limit.patch`, `build/make-charger.sh`), and `poco-charge.service` / `charge-limit` sets 1 A unless a computer talks to the phone. Measured while streaming: battery -73 -> +378 mA, charger 4.70 V at 817 mA. **Do not raise the battery's charging current (0.5 A) before the battery temperature can be read.** Not tested: a real computer port with this, unplugging.
- Chrome installs two launchers; `/usr/local/share/applications/com.google.Chrome.desktop` with `Hidden=true` hides the second one (phone only).
- **Memory card slot (2026-12-26): reading and writing work.** `build/make-sdcard.sh OUTDIR` builds three modules (no flash): `camellia-sdcard` (corrected slot description, source in `patches/sdcard/`), `camellia-sd-power` (MT6360 LDO3 and LDO5 only, the same chip has rails Android names VDRAM/VMDDR), `camellia-sd` (= mtk-sd, renamed and without aliases, otherwise udev loads it at start with the wrong addresses). The boot image's own description is wrong (top registers 0x11ef0000 instead of 0x11c70000, clk26m placeholders, fake supplies). Start: `poco-sdcard.service` -> `/usr/lib/poco/sdcard-start` (skips itself after a freeze, `/var/lib/poco/sdcard-loading`; off switch `/etc/poco-no-sdcard`); opening: `64-poco-sdcard.rules` -> `poco-sdcard-mount@.service` -> `/run/media/krishna/NAME`. Tests: `tools/tests/sdcard-try.sh`, `sdcard-write.py` (new files only). Bus limited to 25 MHz: read 10.9, write 8.1 MB/s. **Not checked yet: a restart with it installed, taking the card out while running, a higher clock.** The user's card holds real documents: never format it.
- **Do not read `/sys/kernel/debug` clk_summary, gpio or pinctrl on the running phone.** While I did (2026-12-26 12:41 and 12:42) the charging chip stopped answering (-6 until restart), the backlight timed out and the storage reset itself twice. Which of the files does it is not known.
- Typing bar (2026-12-26): `keyboard-auto` shows the text of the focused field on top of the keyboard, passwords as dots. Off: `touch ~/.config/poco-no-typing-bar`. Works in Chrome and Opera; GTK4 apps answer slowly and do not report a field that has the focus from the start (then the keyboard button is needed). Test: `tools/tests/keyboard-preview.sh`.
- Google Chrome (2026-12-26, from Google's own .deb, adds their apt source): Opera has no H.264, AAC or Widevine, so sites like Physics Wallah say "No compatible source was found". Launcher `/usr/local/bin/google-chrome-stable`. Opera is still the default browser (`update-alternatives`, `mimeapps.list`). Not in the image build.
- Moonlight kicked out twice (12:02:58, 12:09:15) with "Failed to verify tag": Sunshine ends the stream when one message from the TV fails its check. `sunshine-patch` makes `/usr/local/lib/poco/sunshine`, which only drops that message (one instruction, checked by hash). Why the message is bad is **not known**; it was only seen after the remote's buttons were switched on, and my tests loaded the phone at both times. Count: `journalctl --user -u poco-moonlight | grep "verify tag"`. New Sunshine version: find the `bl session::stop` after that text again.
- Sunshine app in Phosh (2026-12-26): `sunshine-app`, first favourite; Sunshine's own icon is hidden (it starts a second copy without our settings). Its on/off switch has not been tried on the running stream.
- TV remote buttons (2026-12-26): Moonlight sends a TV remote as a game controller, so `controller = enabled`, `gamepad = xseries`, `/dev/uhid` for group input (`63-poco-remote.rules`), `remote-scroll` turns up/down into the wheel. In Moonlight on the TV, Gamepad Settings > "Automatic gamepad presence detection" must be **off**, otherwise Sunshine logs "ControllerNumber [0] not allocated" and drops the buttons. The user confirmed scrolling with the real air remote. Test: `tools/tests/remote-scroll.sh`.
- **Moonlight instead of VNC for the TV (2026-12-26):** Sunshine 2026.914.233613 (`moonlight-setup`, needs root, checks the sha256) films display `:5` over X11 and compresses with x264 ultrafast (one core for 720p30); user service `poco-moonlight`, settings in `/usr/share/poco/moonlight`. Its udev rule is masked on purpose: without `/dev/uinput` it falls back to XTest, so mouse and keys go to the TV desktop and not to Phosh. No file capabilities needed. Laptop test: 30.0 pictures/s, 0% lost, 14.5 ms on the phone, mouse exact. Sound goes into the stream (own output `sink-sunshine-stereo`) and back to AirPlay afterwards. Pairing: `moonlight-pair [PIN]` through the local API (GET `/api/pin` gives the id). Settings page only from the phone itself. Not in the image build yet.
- `doctor video` first reported "no video" in the user's own chat: chat and visible terminal cover the browser completely. It now raises the browser while measuring and restores the window order; `show` waits for the command before instead of answering "busy" (the model kept repeating). Test: `tools/tests/video-covered.sh`.
- Before clicking on the TV run `tools/tests/tv-idle.sh`.
- Bars broken on 2026-12-26 (swapped, all buttons empty) after "add Opera to the bottom bar": the cause was the old `tools/tests/desktop-hidden.sh`. It set HOME after `dbus-run-session`, so the test's xfconfd wrote into the real `~/.config/xfce4`. It showed only when the real xfconfd (which had stopped, reason unknown) started again and read the files. Fixed: HOME is set before dbus, the test compares checksums of the real settings. `doctor desktop` refills empty buttons from `~/.config/xfce4/panel/launcher-N`. Always run settings tests with their own HOME **before** dbus starts.
- Voice Mode: Newelle 1.6.2 ends the session after "I didn't catch that" and leaves a dead bubble. `/usr/share/poco/newelle/poco_voice.py` (a Newelle extension, copied into its `config/extensions` at every start of the assistant, active after Newelle restarts) listens again up to 3 times and makes the bubble clickable after errors and silence. Test: `tools/tests/voice-again.sh` (invisible desktop, fake microphone). Recognition is Google, `en-US`; `en-IN` gave the same results with computer-made speech, not tried with a real voice.
- TV sound needs the app **MirrCast TV** open on the TV; closed means no AirPlay output on the phone. `poco-tv-volume` wakes a new output (without it the panel shows it as muted) and restores the last volume.
- Newelle traps: its own file tools only see the inside of its sandbox (switched off); the app works from the settings copy in its `profiles` key, so changes must go into both; paths outside the home folder always ask unless listed in `path-security-levels`; delete `~/.config/poco-assistant` to apply our settings again.
- Tested 2026-12-26: typed and spoken requests (spoken through a virtual microphone), a real change (Opera icon), 51 permission rules. Google's free models are often overloaded (error 503), the light ones least; free limits are only shown in AI Studio. Open: real voice in the room, a `sudo` install through the visible terminal.
- It must be started from the TV desktop: that one has its own message bus, and commands started over the phone's bus open their windows on the phone.
- Assistant notes rewritten for Moonlight (2026-12-27): sound goes with the picture (`sink-sunshine-stereo` while connected). Only the notes changed. **Still old in the scripts:** `doctor sound` (also part of plain `doctor` and the "Fix problems" icon) talks about MirrCast/VNC and can select an AirPlay output over the Moonlight one; `doctor video` measures delivery only for VNC; `/run/user/1000/poco-moonlight` stays after the TV disconnects, so `doctor desktop`, `tools/poco status` and `screen-watch` still count the TV as watching.
