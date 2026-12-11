# Catavan

**An open source video editor based on [Kdenlive](https://kdenlive.org), with an editing workflow inspired by VEGAS Pro.**

> **Version 0.4.0**. Tested, but not in depth: unexpected bugs may show up, and the ones reported will be fixed in an
> upcoming update. As with any new editor, keep backups of your projects. The Windows packages of 0.4.0 are coming
> soon (Linux only for now).

## Why

I edited in VEGAS Pro for years and got tired of it. It's closed, paid and runs only on Windows. Open source editors
are great, but none of them felt like VEGAS when editing: the playhead jumps when you click, there's no real auto
ripple, overlapping two clips doesn't make a crossfade, and so on.

Catavan is my attempt at an open source editor that comes as close as possible to the VEGAS editing experience.
It doesn't start from scratch. It's **Kdenlive 26.08.2 and MLT 7.42.0** with changes to how the timeline and the
monitors behave.

## What to expect

- **Same interface as Kdenlive.** Panels, menus, effects, compositions, titles and rendering all work as in Kdenlive.
  What changes is mostly *behaviour*: clicks, drags, trims, shortcuts and playback. The only visible difference is the
  default arrangement of the panels: two areas on top instead of three, media on the left and the monitors on the
  right, as in VEGAS. All the panels are still there.
- **Changes can be switched off.** Almost every feature is an option in *Settings → Configure Catavan… → Timeline*,
  under **Catavan:**, and they are **on by default**. Turning one off brings back the original Kdenlive behaviour.
  The playback that keeps going after a click on the ruler uses Kdenlive's own *Pause playback when seeking* option,
  which Catavan turns off by default. The panel layout is just the default one, so you can switch layouts as usual.
- **Projects are Kdenlive projects.** Catavan saves regular `.kdenlive` files, which open in the official Kdenlive.
  One exception: clips set to WSOLA play with Rubberband there.
- **Separate from an installed Kdenlive.** Catavan has its own settings (`~/.config/catavanrc`), data folder
  (`~/.local/share/catavan`), translations, executables (`catavan`, `catavan_render`) and application ID, so the
  two can be used side by side without touching each other's settings.

## Features

### Playhead and clicking

- **Separate action cursor during playback.** As in VEGAS, clicking the timeline while playing doesn't stop or move
  the playback. It places an *action cursor*, and split, markers, paste and the other position-based actions use it.
  When playback stops, the playhead stays where it stopped.
- **Clicking a clip moves the playhead there.** Dragging still moves the clip without touching the playhead.
- **Clicking the ruler doesn't pause playback.** Playback continues from the clicked point.
- **The view lets go of the playhead when you look elsewhere.** During playback, the timeline follows the playhead
  until you scroll it or place the action cursor. It follows again after playback stops and restarts.
- **Right-clicking the ruler doesn't move the playhead.** The menu opens and playback goes on. Adding a marker
  (G) no longer makes the playhead jump to it a moment later.

### Editing

- **Auto Ripple.** The Spacer tool button becomes an **Auto Ripple** toggle (shortcut **Ctrl+L**) with a
  *Clips Only / Clips and Markers* menu. You stay in the Selection tool, and while it is on:
  - moving a clip moves everything after it, on all tracks;
  - deleting a clip closes the gap on all tracks;
  - trimming a clip edge ripples what comes after it;
  - in the *Clips and Markers* mode, markers move too, and regions (markers with a duration) follow what they mark:
    a region around the edit grows or shrinks with it.
  - in the *Keep Sync* mode (the default), when deleting or shortening a clip pulls a track back, the clips grouped
    with the pulled clips come along, and so on through their groups, only as far as the free space of all those
    tracks allows. Deleting only the audio of a video, the next video stays in sync instead of losing its audio: if
    there is no room on its video track, nothing moves. *Each Track Alone* pulls every track as far as it can.
- **Free track layout.** Audio and video tracks can be in any order: Add Track puts an audio track above or below any
  video track (and the other way round), and Move Track Up/Down crosses tracks of the other kind. Drop a video with
  audio on a video track and its audio goes on the audio tracks right below it, one track per audio stream; a track
  with a clip in the way is skipped, and the missing tracks are created, with no dialog. Dropping it on an audio track
  does the same as dropping it on the video track above. While you drag, the clip and the tracks it will create are
  already shown (the new tracks in grey, marked "New track"), and leaving the timeline removes them.
- **Dropping a clip pushes the following clips.** Drop a clip from the bin between two clips and the next ones move
  forward by the full length of the new clip. With Auto Ripple, this applies to all tracks and markers.
- **Automatic crossfade when clips overlap.** Drag a clip over the start or end of another clip on the same track
  and the overlap becomes a crossfade: dissolve on video, mix on audio. A live preview with the fade curves is shown
  while dragging. Works with Auto Ripple, and undo/redo works in one step. Dragging the edge of a clip over the next
  (or previous) clip does the same: the clip grows over it as a crossfade, and so do the grouped clips that follow that
  edge (with its audio, for instance). As in VEGAS, the crossfade is just the overlap: trimming either edge back
  shortens it, and moving the edge off the other clip removes it.
- **Split with S, at the action cursor.** S splits the selected clips, or the active tracks when nothing is
  selected. X selects the Selection tool, and the Razor tool keeps its button without a shortcut.
- **Grouped clips while trimming.** Trimming one clip of a group pushes the edges of the other members when it
  reaches them, and each clip stops at the end of its own media.
- **Flat groups, as in VEGAS.** Grouping clips that are already in a group joins everything in one group, with no
  group inside another. Click a clip of a group and choose Ungroup: only that clip leaves (even the video of a clip
  with audio, whose audio stays grouped) and the others stay grouped. Ctrl+click picks more clips; a group left
  with one clip is removed, and the clip that left stays selected. **U** ungroups and **G** groups, as in VEGAS.
- **Selecting as in VEGAS.** Ctrl+click adds a clip to the selection or removes it. Shift+click selects every clip
  between the last clicked clip and the clicked one: on both tracks and the tracks in between, from the start of the
  first clip to the end of the last. Ctrl+Shift+click adds that range to the selection. Ctrl+drag still scrolls the
  timeline and Shift+drag still draws a selection rectangle.
- **Zone by dragging, as in VEGAS.** Press in an empty part of the timeline (not on a clip) and drag: the zone goes
  from where the drag started to where it ends, ready for a marker from the zone, the smart pre-edit or anything else
  that uses it. The zone shows as a blue area over every track, easy to line up with the clips, and a double click on
  a clip sets the zone to that clip. A click without
  dragging moves the playhead and clears the zone, and the drag snaps like the other edits (Shift turns snapping off).
- **Hover and clicked clip.** The clip under the mouse turns slightly lighter (video, audio, compositions and
  subtitles). In a selected group, the clip you clicked keeps the bright selection border and the others get a darker
  one, so you can tell which one it is.
- **No Mix Clips.** Since overlapping clips makes the crossfades, the Mix Clips action is hidden and a double click
  on a clip edge no longer creates a mix. Dropping a transition from the list on a cut still does.
- **Frame preview while trimming and moving.** While you drag a clip edge, the project monitor shows the frame at that
  edge instead of the playhead frame (the audio keeps playing). With the playback paused, moving a clip over the
  playhead shows the frame of the clip that passes under it.

### Markers

- **M adds a marker** at the action cursor or playhead, as in VEGAS (G in Kdenlive).
- **Right-clicking the ruler** offers **Add Marker**. It only adds a marker, and never removes one the way the
  Add/Remove toggle does.
- **Right-clicking a marker** offers **Edit Marker** and **Remove Marker** for that marker, and no Add entry.

### Playback and audio

- **Adjustable playback speed in the monitors.** A speed slider in the status bar goes from 0x to 4x in 0.01 steps.
  J/L change the speed in 0.25x steps, reverse goes down to −4x, and K goes back to 1x. A **Pitch** box keeps the
  voice pitch at other speeds.
- **WSOLA time stretching.** This is a port of Chromium's WSOLA algorithm (the one Chrome uses for 1.5x/2x
  playback), added as a new MLT filter. In the **Clip Speed** dialog, the pitch compensation is chosen per clip:
  *None / Rubberband / WSOLA*. It also keeps the pitch on the monitor speed slider.
- **Waveforms in sync with what you hear.** Some recordings (from phones, for instance) start their video a little
  after their audio. Kdenlive plays them in sync with their video but drew the waveform from the start of the audio,
  so two recordings lined up by their waveforms played out of sync. The waveform now starts where playback starts.
- **Stable waveform while trimming.** Dragging a clip edge no longer redraws the peaks of the whole clip (it was
  most visible on clips with a speed change).
- **Volume curves on audio tracks.** **V** (*Sequence → Show Volume Curves*) shows a volume line over each audio
  track, as in VEGAS: double-click adds a point, drag moves it (Shift locks the time, Ctrl the volume), right-click
  sets the curve to the next point (Smooth, Linear, Fast, Slow, Hold). *Lock Volume Points to Clips* (next to Auto
  Ripple) makes the points follow the clips that are moved, trimmed or rippled. With the VEGAS shortcuts, *Insert/Overwrite
  Clip Zone in Timeline* move to Shift+V and Shift+B.
- **Speed ramp.** *Speed Ramp…* in the clip menu changes the speed of a clip gradually between two values, keeping
  all of its content (the clip gets longer or shorter and pushes the clips after it). The pitch is kept with
  *None / Rubberband / WSOLA*, as in the Clip Speed dialog.

### AI editing

Everything is in *Sequence → AI Editing* (also in the clip menu of the timeline). The transcription runs on your
computer, with no account and no upload; the AI agents are separate tools you choose.

- **Word-level transcription.** *AI Setup…* installs the transcription engine (WhisperX, in its own Python
  environment) and chooses its model, language and glossaries (names and terms it should spell right). It uses an
  NVIDIA GPU through CUDA, other GPUs through Vulkan (whisper.cpp), or the CPU; long videos are transcribed in blocks.
  *Transcribe Again* redoes the media of the part being pre-edited with the current settings. The files of the transcription go into a
  `transcripts` folder next to the media.
- **Smart pre-edit, in two steps, on the part you choose.** Drag over the timeline to make the blue zone around that part (or select its clips)
  and pick the audio track that holds your voice: only that part is analyzed and cut, so gameplay or other stretches
  you edit by hand stay as they are. The voice is transcribed from the audio stream that track plays. The clips are
  locked and only the marks can change, so nothing gets out of place while you review:
  1. **Pauses and breaths:** silences, breaths and other sounds between the words are marked, with a panel to
     calibrate the margins, the shortest pause and the kinds to mark. Long pauses get their own color to check first.
  2. **Retakes:** stretches said again (found by repeated words, or suggested by an AI agent) are marked in red. A
     retake you keep doesn't come back on the next pass.

  Each mark covers every track, as the cut will. Click a mark to select it, drag its edges (they snap to clip edges,
  to other marks and to the playhead), S splits it, Delete or its × keeps that part, and marks dragged onto each other
  merge. **✚ Mark Part** marks by hand what the transcription missed; those marks are kept in the project. ◀ / ▶ and
  the overview map of the bar walk through the marks, and **Remove Marked Parts** cuts them all, with ripple, as one
  undo step. Other cameras and video-only clips just follow the cuts.
- **Automatic subtitles.** Subtitles from the transcription that follow every cut, trim and move of the clips, with
  Shorts/Reels style options such as the highlight of the spoken word (*Subtitle Options…*).
- **Editing with an AI agent** (Claude Code, Codex…). *Prepare Folder for AI Agents* writes `AGENTS.md`/`CLAUDE.md`
  next to the project, explaining `catavan_agent.py`: the agent reads the edited timeline as text, marks retakes and
  suggests images, videos, animations, layout changes, sound effects, music and on-screen text for stretches of
  speech (also as real files from a resources folder). Saying "start" to the agent makes it do a whole first pass.
  The suggestions show as colored zones on their own tracks, follow every edit, and the **AI** button hides them; the
  × of a zone dismisses it, and the agent sees that.

### Mouse

- **The mouse wheel zooms the timeline** and Ctrl+wheel scrolls it, the other way round from Kdenlive.
- **Zoom centers on the action cursor**, or on the playhead when there is no action cursor, not on the mouse.

### Timeline performance

- Dropping a dragged clip on a large project took about 2 seconds (the timeline colors were recomputed for every
  clip); now it's immediate.
- Dragging no longer lags behind the mouse on long drags (only the last mouse position of each step is processed).
- Zooming a project with hundreds of clips is lighter: only the clips in view follow the zoom. Video thumbnails can
  be limited to clips wider than a thumbnail (menu of the video thumbnails button), which saves more.
- With Auto Ripple or crossfades, the edges where the dragged clips were no longer attract the snap when zoomed out.

### Layout

- **Two areas on top by default.** On the left are the project bin, effects, compositions and the library. On the
  right are the project monitor and the clip monitor, as tabs of the same area.

## System requirements

- **RAM: 8 GB minimum, 16 GB recommended.** Rendering is tuned for speed: it processes several frames at once and
  keeps whole frames in memory. A 5-minute project with 3840x1080 recordings, rendered to 1080p, peaked at 2.6 GB
  with one thread and 3.5 GB with four, on top of the ~2 GB used by the editor itself. Higher resolution sources
  need more.
- **GPU (optional):** an NVIDIA card makes rendering much faster, with hardware decoding (needs about 1.5 GB of free
  video memory) and the NVENC encoders.
- **AI transcription** (AI Editing): fastest on an NVIDIA GeForce 20 series or newer (CUDA). Other GPUs (Intel and
  AMD, integrated ones included, and older NVIDIA cards) run it through Vulkan; without a usable GPU it runs on the
  CPU, in about the length of the speech or longer.
- **Low on memory?** Lower the thread count in *Parallel Processing* in the render window (two threads give most of
  the speed), or turn hardware decoding off (*Settings → Run Config Wizard…*).

### Faster rendering

With an NVIDIA card, Catavan turns on hardware decoding by itself the first time it finds the card (the configuration
wizard checks the hardware on the first start). It can be turned off, and stays off, in *Settings → Run Config
Wizard…* → **Enable hardware decoding**. Two more settings in the render window give the fastest render (the
5-minute project above rendered in 4 min 43 s):

1. The **Hardware Accelerated (experimental) → NVENC H264 VBR** preset.
2. **Parallel Processing**, with 4 threads. Catavan turns it on by default.

Without an NVIDIA card, parallel processing still helps, and *Enable hardware decoding* in the configuration wizard
can be tried with other cards (VA-API, D3D11).

## Installing on Linux

Download a package from the [Releases](https://github.com/Matheus290/Catavan/releases) page:

- **AppImage:** one file, nothing to install. Make it executable (`chmod +x Catavan-*.AppImage`) and run it. It needs
  a recent distribution (glibc 2.42 or newer: Ubuntu 25.10, Fedora 43, Arch and newer). On older ones, use the
  Flatpak.
- **Flatpak:** `flatpak install --user Catavan-*.flatpak`, then `flatpak run com.hexoby.Catavan` or the application
  menu. It downloads the KDE runtime from Flathub the first time.

Both carry the same build of Catavan, MLT and FFmpeg (with NVENC/NVDEC for NVIDIA drivers 550 or newer, VA-API and
QSV) and keep their settings apart from an installed Kdenlive.

## Installing on Windows

Download from the [Releases](https://github.com/Matheus290/Catavan/releases) page (Windows 10 or 11, 64-bit; the
0.4.0 packages are coming soon):

- **Installer** (`Catavan-*-windows-x86_64-setup.exe`): installs into `Program Files` with Start menu and desktop
  shortcuts, and adds Catavan to the "Open with" list of `.kdenlive` projects without changing their default app.
  Uninstall it from *Settings → Apps → Installed apps*.
- **Portable** (`Catavan-*-windows-x86_64.zip`): extract it anywhere and run `Catavan.cmd`, or `bin\catavan.exe`
  directly. Nothing is installed: deleting the folder removes Catavan.

Both keep the settings in `%LOCALAPPDATA%\catavanrc` (uninstalling leaves them). They carry FFmpeg with NVENC/NVDEC,
so the NVIDIA tips above work the same way. The installer is not signed yet, so Windows SmartScreen may warn about an
unknown publisher: choose *More info → Run anyway*.

## Building

Catavan is built from source on Linux or on Windows (see below).

```bash
./setup.sh      # installs the build dependencies (asks for your sudo password)
./build.sh      # builds MLT and Catavan into ~/.cache/catavan-build and starts Catavan
```

- `./build.sh run` starts the already built Catavan.
- `./build.sh --help` lists the other options.
- MLT is built with its optional modules: Glaxnimate (animation clips), OpenCV (motion tracker) and RNNoise (noise
  reduction). `EXTRA_MODULES=0 ./build.sh` leaves them out for faster builds. On Debian/Ubuntu, where RNNoise has no
  package, `build.sh` builds it from source.
- After a build, `source ~/.cache/catavan-build/env.sh` puts `catavan` and `melt` in your `PATH`.

The build has been tried on **Ubuntu 26.04** and **Windows 11**. `setup.sh` also has Fedora, openSUSE and Arch paths, not tried yet. Kdenlive 26.08 needs Qt ≥ 6.10, KDE Frameworks ≥ 6.21 and KDDockWidgets ≥ 2.4.

### Windows

Install [MSYS2](https://www.msys2.org/) (`winget install MSYS2.MSYS2`), open the **MSYS2 UCRT64** shell and run the
same `./setup.sh` and `./build.sh` from the repository folder. The build goes to
`C:\msys64\home\<user>\.cache\catavan-build`; after a build, `catavan.cmd` in that folder starts Catavan without the
MSYS2 shell.

### Repository layout

```
setup.sh        build dependencies and sources
build.sh        builds MLT, the WSOLA command line tool and Catavan
versions.env    Kdenlive and MLT versions the fork is based on
patches/        catavan.patch: every change against the original Kdenlive and MLT sources (setup.sh applies it);
                one diff per feature for reading (<feature>.diff, with its file list in <feature>.files)
src/            Kdenlive and MLT sources with the Catavan changes (not in the repository: setup.sh downloads the
                original tarballs and applies patches/catavan.patch)
upstream/       untouched Kdenlive and MLT sources, used to produce the patches (not in the repository: setup.sh
                downloads and extracts them)
packaging/      Flatpak manifest and AppImage scripts (packaging/flatpak/build.sh, then packaging/appimage/build.sh);
                the Windows installer and .zip (packaging/windows/build.sh, in the MSYS2 shell after ./build.sh)
tools/          make-patch.sh, the WSOLA command line tool and the playback speed test tools
DEVELOPMENT.md  how each feature works, decisions, tests
```

## Known issues

- **Grouped clips at the start of the timeline:** fixed in 0.2.0 for the normal drag (the group stops at the start
  and keeps its parts in line). With Auto Ripple on, this case is not covered by the automatic tests yet: if the parts
  of a group go out of line, undo (Ctrl+Z) and please report it.
- **Cutting inside a crossfade** (also in Kdenlive) could leave the track in a broken state: fixed in 0.3.0 (the cut
  keeps the crossfade on the side it belongs to). If a cut near a crossfade still looks wrong, undo (Ctrl+Z) and please
  report it.

- **AI engine on Windows:** new in 0.4.0 and the least tested part. If *AI Setup… → Install* fails, please report it
  with the text of the installation window.

## Reporting bugs

Please open an issue **on this repository**. Catavan is not Kdenlive: **don't report Catavan bugs to KDE**. Feedback
from VEGAS users is especially welcome, for example behaviour you miss or something that works differently from
VEGAS.

## Credits and license

- Catavan is an **unofficial fork of [Kdenlive](https://kdenlive.org)**. Almost everything in it (the editor, the
  effects, rendering, the whole interface) is the work of the Kdenlive authors and the KDE community. Huge thanks to
  them.
- It includes a modified **[MLT](https://www.mltframework.org)**. The WSOLA code is ported from **Chromium**
  (`media/filters/audio_renderer_algorithm.cc`, BSD-3-Clause), and its original copyright notice is kept.
- License: **GPL-3.0** (see [LICENSE](LICENSE)), the same as Kdenlive. Each source file keeps its own license header.
  The MLT parts keep MLT's licenses (LGPL-2.1, with some GPL modules).

Catavan is not affiliated with or endorsed by KDE, the Kdenlive project or VEGAS Creative Software. "VEGAS Pro" is
mentioned only to describe the workflow that inspired it.

If some of these features turn out to be useful, I'd be glad to propose them to Kdenlive upstream.
