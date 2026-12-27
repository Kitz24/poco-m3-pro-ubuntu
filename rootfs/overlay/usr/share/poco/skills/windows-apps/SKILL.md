---
name: windows-apps
description: "Windows programs on this phone (Wine, Hangover, .exe, .msi): install, open, find, close or remove one, and find out why one does not start, crashes, is slow or shows an error. Load this first for anything about Wine, exe files, WinRAR, Notepad++ or another Windows program."
---
# Windows programs (Hangover = Wine 11 for ARM)

Run every command below in the visible terminal: `/usr/lib/poco/show 'COMMAND'`. None of them needs a password unless it starts with `sudo`.

## A program does not work
1. `/usr/lib/poco/windows check NAME` (or a full path in quotes). It starts the program, waits for its window and explains missing files, .NET problems, crashes, wrong file types. It takes up to 40 seconds.
2. Read the lines `PROBLEM` and `DO THIS`. Do what `DO THIS` says, or tell the user if they must click something. Lines under `messages` are mostly harmless when the window opened: do not present them as errors.
3. Check again with step 1. The last line `RESULT` is the truth: tell the user exactly that, never something better.
4. Still broken after two different tries: say so plainly and offer a Linux program for the same job (table below). Do not keep trying random settings.

Not possible here, say it at once: games with anti-cheat, programs with their own driver, USB dongles, Microsoft Store apps, 16-bit programs, current Microsoft Office and Adobe programs (too big for 4 GB memory).

"Does X work?" or "is X installed?": run `windows check X` alone, not joined with other commands. `which` and `apt` do not know Windows programs. No result, or the command did not run: say you could not check it. Never answer from a guess.

## Commands
| Wanted | Command |
|---|---|
| what is installed, what is running, memory | `/usr/lib/poco/windows status` |
| open a file or installer | `/usr/lib/poco/windows-app "FILE"` |
| close one program | `/usr/lib/poco/windows stop NAME` |
| close all (unsaved work is lost, ask first) | `/usr/lib/poco/windows stop-all` |
| remove a program (a window opens, the user clicks) | `wine uninstaller` |
| settings, larger text (tab Graphics, dpi) | `winecfg` |
| icon on the desktop | `/usr/lib/poco/desktop-icon NAME` for menu entries, see below for Windows ones |

Windows programs are in the menu after installing. Their menu files: `~/.local/share/applications/wine/Programs/`. For a desktop icon copy that file to `~/Desktop` and `chmod +x` it.

## Where files are
`C:` is `~/.wine/drive_c`. `Z:` is the whole phone, so home is `Z:\home\krishna`. Documents, Downloads, Desktop, Music, Pictures, Videos in Windows programs are the user's real folders. The memory card usually is `E:`.

## Good to know
- A game with its own starter (see "Learned" in `~/AGENTS.md`) is started only with that starter or its desktop icon, never with `windows-app` or `wine`: it has its own Windows folder and screen settings.
- The keyboard does not open by itself in Windows programs: the user clicks the keyboard icon at the top right.
- First start 5 to 20 seconds. Slow afterwards: `windows status`, close other programs.
- 32-bit programs can use a second translator. Try it when a 32-bit program crashes: `HODLL=libwow64fex.dll wine "FILE"` (the normal one is wowbox64.dll).
- Error about Visual C++ (`MSVCP`, `VCRUNTIME`, `MFC`): vc_redist.x86.exe or vc_redist.x64.exe from microsoft.com. Never single DLL files from the web.

## Never
- Never delete `~/.wine` or run `wineboot` with a new prefix to "reset" it: all installed programs and their data would be gone. If nothing else is left, ask the user, and rename it instead: `mv ~/.wine ~/.wine-old`.
- Never delete through `Z:`, `E:` or the linked folders: these are the user's real files.
- Never install `wine`, `wine64` or `box64` with apt: they replace Hangover and break it.
- Never download cracks, key generators or programs from unknown sites. Use the maker's own site.

## Linux programs for the same job
| Windows | Here |
|---|---|
| Microsoft Office | LibreOffice (installed) |
| WinRAR, 7-Zip | the file manager opens archives itself; `sudo apt install 7zip` |
| Notepad++ | `sudo apt install mousepad` |
| Photoshop, Paint | `sudo apt install gimp` or `pinta` |
| Adobe Reader | Chrome (opens PDFs already) |
| VLC, media players | VLC (installed) |
