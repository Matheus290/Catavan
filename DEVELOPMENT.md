# Catavan — development notes

How each feature works, the decisions behind it and how it was tested. For users, see `README.md`.

## Conventions

- **Every feature is behind an option** in `kdenlivesettings.kcfg`, shown in Configure → Timeline under
  "Catavan:". The fork options are **on by default**: `pitchMethodPerClip`, `trimEdgePreview`, `actionCursor`,
  `splitShortcut`, `deleteMarkerMenu`, `clickOnClipSeeks`, `markersKeepPlayhead`, `autoRippleTool`,
  `dropPushesClips`, `monitorSpeedSlider`, `wheelZoomsTimeline`, `groupTrimPush`, `overlapCrossfade`,
  `scrollReleasesPlayhead`, `ungroupSelectedOnly`, `removeMixClips`, `vegasShortcuts`, `volumeCurves`, `clipHighlight`, `transformMirror`, `groupTracksIndependent`, `shareSpeedProducers`; the original
  `timelinemousezoomonplayhead` and `parallelrender` are now on too. Off on purpose:
  `rippleTrimLive`, the original `pauseonseek` and the initial state of the `autoRipple` toggle. New options
  follow the same rule.
- **Minimal patches:** `patches/<feature>.files` lists the files of a feature, `tools/make-patch.sh <feature>`
  writes `patches/<feature>.diff` against `upstream/`. The diffs are cumulative: when two features change the same
  file, both diffs carry the whole changed file. `tools/make-patch.sh` without arguments lists changed files that
  belong to no feature (the icons and splash pictures of the branding are binary and listed there on purpose).
- **The repository has no sources:** `src/` and `upstream/` are not in Git. `patches/catavan.patch` (`git diff
  --binary`, every change including the icons) is what `setup.sh` applies to the downloaded tarballs to create `src/`.
  `tools/make-patch.sh` rewrites it after each feature diff; `tools/make-patch.sh --all` rewrites only it. **Run it
  before every commit** that changes `src/`. `setup.sh` never touches an existing `src/`.
- **Code comments** of the fork start with `Catavan:`; option labels and translation contexts too.
- **Translations:** new strings get a pt-BR translation at the end of `po/pt_BR/kdenlive.po`, with a `#. Catavan`
  comment.

## Features

### Identity (patch `branding`)

- Internal name `catavan`: `~/.config/catavanrc` (`catavan-appimagerc` / `catavan-flatpakrc` in the packages), data in `share/catavan` and `~/.local/share/catavan`, kxmlgui
  `kxmlgui5/catavan/catavanui.rc` (an alias of `kdenliveui.rc` in the qrc), lock file `catavanlock`,
  `catavan.notifyrc`, `catavan_*.knsrc` (downloads in `catavan/...`), executables `catavan`/`catavan_render` (the
  CMake targets stay `kdenlive`/`kdenlive_render`, through OUTPUT_NAME), D-Bus `com.hexoby.catavan`.
- App ID: `CATAVAN_APP_ID` in `CMakeLists.txt`, also written in `data/kdenlive.notifyrc`,
  `data/org.kde.kdenlive.desktop` (X-DBUS) and `data/org.kde.kdenlive.appdata.xml` (own metainfo).
- Translations: domain `catavan`. The sources stay `po/<lang>/kdenlive.po`; CMake copies them to
  `build/po-catavan/<lang>/catavan.po` before `ki18n_install`. `kdenliveui.rc` declares `translationDomain="catavan"`
  (version 252): with upstream's `kdenlive` the menus it defines (Edit, View, Sequence, Markers...) were translated only
  where Kdenlive itself was installed. Interface strings naming the application say Catavan in
  all languages (`tools/rebrand/`). "Kdenlive" stays in format names (project, document, title, layout, JSON, effect
  definitions), the online docs, the funding / get involved texts and the update reminder.
- Version: `CATAVAN_VERSION` (About, `--version`, splash, wizard). `KDENLIVE_VERSION` is still written in saved
  projects, OTIO and subtitles, and used by the update reminder (`checkForUpdate`, now off by default).
- Wizard subtitle: "Based on Kdenlive %1, using MLT %2". Help → Donate (KHelpMenu, which would open
  `kde.org/donate?app=catavan`) becomes "Donate to Kdenlive…" and opens `https://kdenlive.org/fund/`; it is rewired in
  the same place as the help contents action, so it survives a UI rebuild.
- Repository `CATAVAN_REPOSITORY` (CMake, https://github.com/Matheus290/Catavan): About homepage and "Source code" line,
  bug address (Report Bug and the crash dialog would otherwise go to bugs.kde.org; Help → Report Bug is rewired to open
  `<repository>/issues`), splash "What's New" (`<repository>/releases`). The metainfo carries the same URLs and
  developer id `io.github.matheus290`.
- About: the Kdenlive component shows `KDENLIVE_VERSION` (`KDENLIVE_FULL_VERSION_STRING` is empty outside a Kdenlive
  git checkout) and links to kdenlive.org; the roles of the Kdenlive authors are wrapped in "Kdenlive: %1", which keeps
  their existing translations.
- Splash: upgrade and donate bars say Catavan is based on Kdenlive and link to kdenlive.org without the Kdenlive campaign
  parameters. Upgrade detection compares `CATAVAN_VERSION`, the version the splash stores as last seen.
- Art: own icons (theme name `catavan`, `.desktop` `Icon=catavan`; file type icons `application-x-catavan` and
  `application-x-catavantitle`, set with `<icon>` in `data/org.kde.kdenlive.xml`), `data/pics/catavan-logo.png` and
  splash background. "Made by KDE" and `kde-logo.png` removed from the splash. Credits in `REUSE.toml`: Catavan art
  CC-BY-4.0, title icon LGPL-3.0-or-later (derived from the Kdenlive one). The images are binary and stay out of
  `branding.diff`: they live only in `src/` (originals in `../Arte`).
- Kept from Kdenlive: the `.kdenlive` format, the QML module names
  (`org.kde.kdenlive`), the log categories `org.kde.kdenlive*`, the mime type `application/x-kdenlive` (installed
  under a Catavan file name).
- Tested: builds; starts with `catavanrc`/`catavanlock` in a temporary profile; `catavan --render` of
  `tests/dataset/test-mix.kdenlive` writes the MP4 through `catavan_render`.

### WSOLA pitch compensation per clip (patch `wsola`)

- MLT: new module `src/modules/wsola` (`MOD_WSOLA`, on by default) with the `wsola` filter. It receives the audio
  that `timewarp` relabeled with the frequency f×speed, runs WSOLA at rate (f×speed)/f and returns ≈N/speed samples
  at f (the same duration the rubberband path gives the resampler). It starts over when the frame position is not
  continuous (seek).
- `producer_timewarp.c`: new property `warp_pitch_method` ("wsola" → the new filter, falling back to rbpitch if the
  module is missing; any other value → rbpitch, as upstream).
- Kdenlive: option `pitchMethodPerClip`. Off: the original speed dialog (checkbox). On: "Pitch compensation: None /
  Rubberband / WSOLA" per clip.
  - The compensation became an int (0 none, 1 rubberband, 2 wsola) along the whole Change Speed path (dialog →
    requestClipTimeWarp → useTimewarpProducer → refreshProducerFromBin, undo/redo, cloneClip, copy/paste, reload).
    `ClipModel::{get,set}PitchCompensation` read and write `warp_pitch` + `warp_pitch_method` on the producer.
  - Saved in the project. `warp_pitch_method` is only written on clips that used WSOLA. Upstream Kdenlive/MLT ignore
    the property (they play those clips with rubberband). A WSOLA clip keeps WSOLA with the option off (project data).
- The port (`wsola_algorithm.{h,cpp}`) keeps Chromium's constants, index arithmetic, SIMD (SSE/AVX2/NEON) and even its
  quirks (a wrapping size_t exclusion interval; `FullSearch` starting at `numeric_limits<float>::min()`). Only
  `AudioBus`/`AudioBufferQueue`/`base::` were replaced. Left out: the resampling path (preserves_pitch=false) and the
  renderer's capacity/latency management. The CLI (`tools/wsola-cli`) builds the same file.
- Tested: the CLI was compared by ear with Chrome; the MLT filter output is identical to the CLI (correlation 1.0000)
  at 1.1x and 2x, with the right duration and pitch; seeking gives the same output as a new producer; two clips with
  different methods in one playlist survive a round trip through the XML. WSOLA latency in timewarp: ~10 ms (2x) to
  ~40 ms (1.1x), close to rubberband (~37 ms).
- History: the first version used a global environment variable (`MLT_WARP_PITCH_METHOD`), replaced by the choice per
  clip.

### Edge frame preview while trimming (patch `trim-edge-preview`)

- Option `trimEdgePreview`. Selection tool only; the Ripple tool has its own trimming mode.
- `Clip.qml` (trimIn/trimOut handles): on press and on each duration change it calls
  `TimelineController::showTrimEdgeFrame(clipId, right, size)`; on release/cancel, `hideTrimEdgeFrame()`. `size` is
  the drawn duration when the Auto Ripple trim only draws the clip longer.
- The controller computes the source frame of the edge (in/out × speed, as for the timeline thumbnails) and calls
  `Monitor::showEdgeFrame(binId, frame)` → `VideoWidget::showEdgeFrame`.
- `VideoWidget`: while active, `onFrameDisplayed` ignores the consumer frames (the picture stops, the audio goes on
  since the consumer keeps running) and `m_sharedFrame` gets the edge frame, rendered in yuv420p at the monitor size by
  a clone of the bin producer (no effects) in a thread (QtConcurrent). One render at a time; requests in between are
  merged into the last one. On release, the last consumer frame comes back.
- Limits: the frame of the source clip (no clip effects, no tracks above); not in GPU mode (movit) nor on the mirror
  monitor.
- History: the first version drew a QML `Image` over the video; replaced by swapping the monitor picture itself.
- Moving a clip (same option): `Timeline.qml` (`dragProxyArea.moveItem`) calls
  `TimelineController::showDragFrame(clipId, dragFrame)` on each move, `hideDragFrame()` on release/cancel. With the
  playback paused, among the dragged clip and its group (the selection included), the video clip on the highest track
  whose drawn range covers the playhead (`getMonitorPosition`) shows its source frame there through the same
  `showEdgeFrame`; none under it, the video comes back. The drawn range is the model position plus the offset of the
  dragged clip from `dragFrame` (zero for a normal move, which moves the model live; the fake moves of the crossfade
  and Auto Ripple drags have not moved it).

### Action cursor (patch `action-cursor`)

- Option `actionCursor`.
- `MonitorProxy::actionPosition` (project monitor): -1 = joined to the playhead. `Core::getMonitorPosition` returns
  the action cursor when there is one, so split, markers, guides, paste and the other position-based actions use it
  without changes to each action.
- `Timeline.qml`: a click (or drag) in the tracks area calls `TimelineController::requestActionPosition(frame)`;
  during playback it only places the action cursor and returns true (no seek). When paused, the original seek
  happens. Drawn as a 2 px line in the accent color.
- It joins the playhead again when the playback stops (the playhead stays where it stopped) and on any seek
  (`Monitor::processSeek`: ruler, keyboard, etc.). A click on the ruler still moves the playback.

### Clicks, ruler and markers (patches `click-on-clip`, `markers-keep-playhead`, `delete-marker`, `seek-keeps-playing`)

- `clickOnClipSeeks`: `onClicked` of the `dragProxyArea` in `Timeline.qml` moves the playhead (or only the action
  cursor during playback) to the clicked point. Ctrl/Shift clicks (multiple selection) don't.
- `markersKeepPlayhead`: no seek on right click in `Ruler.qml`/`Timeline.qml`. `GuidesList::selectionChanged` only
  seeks on a key press (event filter) or a click (`pressed` signal): the Markers panel selects a new marker by itself,
  which used to bring the playhead to it a moment after G.
- `deleteMarkerMenu` (ruler context menu): `Ruler.qml` stores `rightClickedGuide`; `TimelineWidget::showRulerMenu`
  shows "Add Marker" away from a marker (`m_addGuideAction`: only adds at the action cursor/playhead, with a message
  if a marker is already there) and "Edit Marker…"/"Remove Marker" on a marker (they act on that marker). The original
  Add/Remove toggle (`add_sequence_marker`, M with `vegasShortcuts`, G upstream) is only removed from this menu (`removeAction`: `setVisible(false)`
  would also disable its shortcut).
- `pauseonseek` (original Kdenlive option) is now off by default: seeking does not pause.

### Split at the cursor (patch `split`)

- `TimelineController::splitClipsAtCursor`: the selected clips under the cursor; without selection,
  `requestClipCutAll(..., allTracksIfNoneActive=true)` (the tracks active for timeline operations, or all tracks).
- Option `splitShortcut` changes the default shortcuts (S = Split, X = Selection tool, Razor without shortcut; needs a
  restart). pt-BR "Cortar" has its own msgctxt.

### Auto Ripple and the pushing drop (patch `auto-ripple`)

- The "Auto Ripple" toggle (action `auto_ripple`, shortcut Ctrl+L with `vegasShortcuts`, M without; button `auto_ripple_button` with a Clips Only / Clips
  and Markers menu) replaces the Spacer tool button, which is hidden (option `autoRippleTool`; state `autoRipple`, mode
  `autoRippleMarkers`). `kdenliveui.rc` went to version 251.
- Only with the Selection tool in the Normal edit mode (`TimelineController::autoRippleActive`).
- Dragging a clip: the `dragProxyArea` refuses the press and the `tracksArea` starts a spacer operation at the clip
  start (all tracks, horizontal only, `rippleDragItem`). No move = a click on the clip (it also calls `showAsset`, as
  the plain click does: a grouped clip is a multiple selection, which shows no effect stack by itself). Only what starts at the clip
  start or later follows (`requestSpacerStartOperation(..., startingAfterOnly)`); a clip starting before and crossing
  that point stays.
- To another track (same kind, audio or video): `rippleDragToMove` ends the spacer operation without moving (markers
  back too) and the drag goes on as a plain move of the clip (`rippleMoveItem`: `suggestCrossfadeMove`, or
  `suggestClipMove` without `overlapCrossfade`; on release `endFakeMove` / `requestClipMove`, as the `dragProxyArea`).
  Nothing is pushed or closed. Back on the clip's track, `rippleMoveToDrag` puts the clip back and starts the ripple
  drag again (`startRippleDrag`, also used by the press).
- Deleting: `TimelineFunctions::rippleDelete` → everything starting at the deleted start or later moves back by
  min(duration, start of the first following item − deleted start), never before that start (`floor` in
  `rippleShift`), each track as far as its free space allows.
- Trimming (`TimelineFunctions::rippleResize`): the clip never moves (its end changes; on the left edge the content
  slips with `requestClipSlip`, the slip coming before the resize when growing). Group members sharing the edge follow
  (each up to the end/start of its material); members whose edge is reached when shrinking are trimmed along
  (`groupTrimPush`). Then the ripple on all tracks, group members included, each item moved alone
  (`rippleMoveItems`, shift per track): left edge → what starts at the clip start or later, never before that start
  (it aligns there); right edge → what ends after the old end, by the same amount. Deleting uses `rippleMoveItems` too.
- Keep Sync (option `autoRippleSync`, default on; Keep Sync / Each Track Alone in the Auto Ripple menu): moving back
  (delete, shrinking trim, left-edge trim), `rippleMoveItems` first computes each track's shift as above, then links
  the tracks holding members of the same group among the moved items (union-find over track ids, chained through
  every group) and gives all of them the smallest shift. A group member that does not move (crossing the edit point,
  or on a locked track) keeps its linked tracks in place. Tracks with no group link still move alone. The group of a
  trimmed clip is the edit itself and links nothing (`syncIgnore`). When the sync made a track move less than its
  free space allowed, `syncLimited` is set and the controller shows "Ripple limited to keep the grouped clips in
  sync". Moving forward (growing, pushing drop, ripple drag) already moves every track by the same amount.
- Crossfades in a ripple: resizing or moving one clip of a mix alone leaves the mix where it was (an inconsistent
  track: "Mix not aligned"). `rippleResize` (for the parts, pushed and following items) and `rippleMoveItems` (for the
  moved items) take the mixes out first (`removeRippleMixes`: the two clips are cut at the mix cut) and put them back at
  the end (`restoreRippleMixes`) between the same clips, with the same cut and transition, when the two clips still
  meet; each side is limited to what is left of the other clip (one frame kept). A crossfade on the trimmed edge so
  moves with it. A ripple trim never makes a clip shorter than its crossfades plus one frame (`rippleMinPlaytime`).
- Slips and moves: `ClipModel::requestSlip` (used by the left edge) changed only the producer in/out, not the copy
  kept by the MLT playlist entry; `mlt_playlist_replace_with_blank` (every move) puts the entry's in/out back on the
  producer, so a moved clip got its old in point back, on one track and not on another (the entry is refreshed by any
  later change of that playlist): audio and video out of sync. The slip and its undo now also call
  `TrackModel::syncClipEntry` (`resize_clip` with the same in/out, which refreshes the entry). Upstream Slip tool too.
- Not live (default, `rippleTrimLive` off): shrinking and the left edge use the normal live trim (the group is pushed
  live); growing the right edge also uses the normal live trim while it fits, and only draws the clip longer once a
  clip is in the way (`requestItemResize` stops at its start: when the result falls short of the request beyond the
  snap distance, the clip is drawn longer). On release, `restoreItemsData` (data from `getGroupData` at the press)
  undoes the preview exactly and `rippleTrimApply` applies everything in one undo step.
- Pushing drop (option `dropPushesClips`, one clip only): the drag uses the fake move (as the Insert mode); on
  release, `TimelineFunctions::insertClipPushing`: a drop inside a clip goes after it; without room, the following
  items move by the whole clip duration on the clip's tracks (all tracks with Auto Ripple; markers too in the Clips and
  Markers mode).
- Markers in a ripple (Clips and Markers mode, and the spacer with markers): every path goes through
  `MarkerListModel::rippleMarkers(position, delta)` (spacer end, ripple shift/delete, closing a gap, ripple trim,
  `moveGuidesInRange` without an end). Markers starting at or after the position move. Range markers (regions) follow
  their content: one crossing the position grows or shrinks with the inserted or removed span, one starting in a
  removed span starts at the cut, one whose whole span is removed becomes a point marker at the cut. Point markers
  inside a removed span stay (as before). The markers move from the last one when moving right, so a moved marker no
  longer replaces one that has not moved yet (`moveMarkers` lost it). Two regions landing on the same frame become one
  (one marker per frame). The drag preview moves the markers after the position (`spacerMoveGuides`); in the Auto
  Ripple drag the regions crossing it also grow or shrink with the drag (`TimelineController::rippleGuidesStart`,
  `rippleResizeGuides`, `rippleRestoreGuides` over `MarkerListModel::setDurationsWithoutUndo`): their durations are
  given back before the undoable ripple on release, which then computes the final shape.
  In the Auto Ripple drag the position is the start of the dragged clip (`rippleGuidesFrame` in `Timeline.qml`), not
  the spacer item (`requestSpacerStartOperation` may return a later clip on another track) nor the click frame (inside
  the clip): with either, a region starting between the clip start and that frame only had its end moved.
- Speed of a ripple move: `requestGroupMove` moved each clip of the group with `requestClipMove` (a delete and an
  insert in the MLT playlist, each refreshing the whole playlist: quadratic). On a 30 min project of ~900 cuts, the
  release of a drag at 20 min took ~1 s in the model and ~4 s in the GUI. Now, on the same-track branch of a final
  move, a track where the moved clips are all the clips from a position on (at least two, no mix with a clip that
  stays, track not locked) is shifted at once: `TrackModel::canShiftClipsFrom` / `shiftClipsFrom_lambda` grow,
  shrink, insert or remove the blank before the first moved clip in each playlist of the track, then update the clip
  positions and snaps (undo: the same lambda back). Other tracks still go clip by clip. Release: ~9 ms in the model.
- Tests: `tests/vegasrippletest.cpp` (includes crossfades in a ripple trim and slipped clips that move; the fast
  shift right, left, from 0 and next to a boundary crossfade, with undo/redo and `checkConsistency`). A random test
  of cuts, ripple trims (with the Track.qml preview), ripple drags with crossfades and ripple deletes on grouped
  audio/video clips, checking sync and `checkConsistency` after each step, found these (600 sequences pass); it is not
  kept in the repository. Cutting inside a crossfade: see `processClipCutInMix` in the crossfade section.

### Grouped clips while trimming (patch `group-trim`)

- Option `groupTrimPush`. `TimelineModel::requestItemResize` (normal trim): besides the members with an aligned edge,
  it pushes the members whose edge is crossed when shrinking and, on the right, also when growing (the member then
  follows up to the end of its own material; `rippleResize` does the same and doesn't move that member in the ripple).
  Growing, each member stops at the end of its own material (upstream the whole resize failed) and a member without
  room is skipped. No ripple between group members.
- A member that grows stops at the next clip on its track, looking at every clip of the track: a clip with a crossfade at
  its other end sits in the other playlist of the track, where the resize alone does not see the clip in the way (unless
  it crossfades with that clip on the side that grows).
- `TimelineController::restoreItemsData` (the live trim put back before the crossfade trim or on release) repeats its
  passes while they bring clips back: two grouped clips that crossfade limit each other, so the first one tried can be
  blocked until the other is back.

### Ungroup only the clicked clips (patch `ungroup-selected`)

- Option `ungroupSelectedOnly`. A plain click on a grouped clip selects the whole group, so the selection alone
  doesn't say which clip to take out: `TimelineController` keeps the clicked items (`setClickedItem`, called by the
  `dragProxyArea` press, the Auto Ripple click on release and the Shift+click on release in `Timeline.qml`, and the
  right click in `Clip.qml`) with the selection they made (`m_clickedSelection`). They only count while the current
  selection is the same set, so any other selection change (rubber band, keyboard, grouping, the spacer group of an
  Auto Ripple drag) makes Ungroup fall back to the original. A Shift+click adds to the previous clicks when the
  selection only grew by the clicked item's group. A Shift+click range (`selectItemsBetween`, vegasSelection) makes the items of the range the
  clicked items (with Ctrl, added to the previous clicks), so Ungroup takes exactly those out of their groups while the
  selection, which holds the rest of their groups, still drags them all. (A first version cleared them on `selectionChanged`; the Auto
  Ripple path left a stale click that still matched a later selection.)
- `unGroupSelection` picks, in order: the clip given by the caller, the selection in single selection mode
  (Alt+click), or the clicked items still in the selection. With none of them (or none in a group), the original
  Ungroup runs. The clips taken out stay selected (and stay the clicked items; Alt+click keeps the single selection).
- Flat groups, as in Vegas (same option): Group (`groupSelection`) calls `TimelineModel::requestClipsGroupFlat`, which
  dissolves the Normal groups of the selected items (top down) and groups all that remains in one group: leaves and
  audio/video pairs (AVSplit groups stay linked). One undo step ("Group clips"). Unchecked, Group nests the groups as
  upstream.
- `TimelineModel::requestRemoveItemsFromGroups`: only the picked items leave, even one part of an audio/video pair. Each
  group on the way from the root to an item is destructed (`ungroupItem`, top down); what remains is flattened into one
  group with the root's type. A pair left whole is grouped again as AVSplit (`isPair`: two clips of the same media, one
  on an audio track and one on a video track); an AVSplit root left without a valid pair becomes Normal (a clip with
  several audio streams). A group left with one member disappears. Undo/redo in one step ("Remove from group").
- Tested: `tests/vegasgrouptest.cpp` (group of three pairs, the video or the audio part alone leaving, two at once,
  nested groups flattened, grouping a group with more clips, a pair alone, undo/redo; a Shift+click range of V1 clips
  through the controller, then Ungroup).

### Selection as in Vegas (patch `vegas-selection`)

- Option `vegasSelection` (on by default). `Timeline.qml`: `root.selectionAnchor` is the last item clicked (plain
  click, the Auto Ripple click, Ctrl+click). A Ctrl+press on an item (`tracksArea.ctrlClickItem`) does not hide the
  cursor: the pan only starts after 5 px of movement; a release without it adds the item to the selection or removes
  it (`setClickedItem(item, true)`, so Ungroup still takes out the clicked items). The Shift+click release (no rubber
  band) calls `TimelineController::selectItemsBetween(anchor, item, ctrl)`, which sets the selection to
  `TimelineModel::getItemsBetween` (plus the current selection with Ctrl). Without a selected anchor, only the clicked
  item. `SubTitle.qml` handles both clicks itself (`selectionClick` keeps the subtitle from moving).
- `getItemsBetween`: the tracks between the two items by position (the subtitle track counts as above the top one),
  the range from the first start to the last end (`getItemsInRange`: items crossing it, end exclusive, compositions
  included), locked tracks skipped, both items always in.
- Unchecked: Shift+click toggles an item and Ctrl+drag pans, as upstream.
- Tests: `tests/vegasselectiontest.cpp` (one track in either order, adjacent clip left out, across three tracks,
  locked track, no anchor). The interface was not driven by the tests.

### Zone by dragging (patch `drag-zone`)

- Option `dragSetsZone` (on by default). `Timeline.qml`: a left press in an empty part of the tracks (the branch that
  clears the selection and moves the playhead) keeps `root.zoneDragFrame`, the press x and the zone before it
  (`zoneDragOld`). Past the start drag distance, the drag sets the zone from the press frame to the mouse frame (both
  through `suggestSnapPoint`, Shift turns snapping off) with `updateZone(old, zone, false)` instead of moving the
  playhead. On release the zone goes back to `zoneDragOld` without undo and is set again with undo ("Set Zone"), so the
  snap points of the zone are those of `setZone`; `onCanceled` only goes back. A press on a clip, Shift+drag (rubber
  band) and Ctrl+drag (pan) are unchanged. A release without drag clears an existing zone to (0, 0), with undo. No
  zone drag in the pause pre-edit.
- The zone over the tracks: `Timeline.qml` `zoneArea` (z 84, below `pauseZones`, mouse-transparent) draws
  [zoneIn, zoneOut) in the highlight color (22% fill, solid border) over the whole tracks viewport, when zoneOut >
  zoneIn and outside the pause mode; `Ruler.qml` hides `RulerZone` in the pause mode too. New sequences start with
  zone (0, 0) instead of Kdenlive's (0, 75) (`ProjectManager::initSequenceProperties`), so no blue block appears
  that nobody set. The smart pre-edit takes the zone as its part first (`CatavanPauses::chooseScope`). A double click
  on a clip or composition (tracksArea `onDoubleClicked`, `getItemAtPos`) sets the zone to its span
  [modelStart, modelStart + clipDuration) with undo ("Set Zone"); not in the pause pre-edit.
- Unchecked: the drag moves the playhead, as upstream.

### No Mix Clips, U ungroups (patch `remove-mix-clips`)

- Option `removeMixClips` (needs restart, read in `MainWindow::setupActions`). The `mix_clip` action is hidden
  (`setVisible(false)`: out of the menus and toolbars, no shortcut) and loses U; `ungroup_clip` gets U besides
  Ctrl+Shift+G (`setDefaultShortcuts`, before `setupGUI`, so shortcuts changed by the user still win).
- `Clip.qml`: the double click on the in/out trim handles no longer calls `mixClip` (read live).
- Kept: dropping a transition from the list on a cut (`insertNewMix`), an explicit choice of transition.

### Hover and clicked clip highlight (patch `clip-highlight`)

- Option `clipHighlight` (read live by the QML). `Clip.qml`: `hovered` = option and `mouseArea.containsMouse` (the
  right-button area that already drives the hover handles); `hoverColor()` raises the HSL lightness by 0.08 and takes
  20% of the saturation, on top of the normal (darker) or selected (full) clip color. Audio clips: the waveform
  (`ClipAudioThumbs.qml`) paints its own background over the clip color, so its `bgColorEven/Odd` go through the
  clip's `hoverColor()` too. Compositions (`Composition.qml`, its own `hovered`/`hoverColor`) and subtitles
  (`SubTitle.qml`, background of the text field under `subtitleClipArea`) get the same hover.
- Border of a selected clip: `root.mainItemId` (the clicked item, already used for the bright red title) keeps
  `selectionColor`; the other selected clips get `Qt.darker(selectionColor, 1.6)`. Only the clicked item itself, as
  the title (its audio/video partner gets the darker border). Selected compositions follow the same rule
  (`Composition.qml` sets `mainItemId` when clicked).
- The Auto Ripple click (its own press path in `Timeline.qml`) did not set `mainItemId`, so the title of the clicked
  clip stayed dark red in that mode: it is set at the ripple press now.

### Vegas shortcuts (patch `vegas-shortcuts`)

- Option `vegasShortcuts` (needs restart, read in `MainWindow::setupActions`): `add_sequence_marker` M (upstream G),
  `group_clip` G besides Ctrl+G (`setDefaultShortcuts`), `auto_ripple` Ctrl+L (M without the option). The Spacer tool
  loses M when Auto Ripple is off (M is the marker). Ctrl+L was free (L seeks forward, Shift+L / Ctrl+Shift+L lock
  tracks).
- `insert_to_in_point` Shift+V and `overwrite_to_in_point` Shift+B (upstream V and B): V is kept for the volume curves
  of the tracks. Shift+V and Shift+B were free. Before the change, V looked like a paste to users: it inserts the zone
  of the clip selected in the bin, not the clipboard (Ctrl+V).

### Automatic crossfade (patch `crossfade`)

- Option `overlapCrossfade`. Works in the plain drag (Selection tool, Normal mode) and in the Auto Ripple drag.
- Plain drag: fake move (as the Overwrite mode). Auto Ripple: the spacer group (the clip and everything after it on all
  tracks) may pass the free space limit (`spacerMinPos` ignored) and the end goes through
  `TimelineFunctions::requestSpacerEndOperation(..., crossfade)` (only when `autoRippleActive()`; the Spacer tool is
  unchanged).
- `TimelineModel::planCrossfadeMove`: each moved clip may cover the end of a clip and/or the start of another one on
  its track; covering a clip, overlapping two mixes or entering an existing mix is invalid, and
  `suggestCrossfadeMove` stops at the last valid position on the way. Compositions and subtitles of the group just
  move along. The clips that stay are looked up by binary search in a list per track sorted by start (`Stay`), built
  only for the tracks asked: a drag step over a track of ~900 clips went from ~31 ms to ~1 ms.
- An overlap of one frame is invalid (the mix is cut in the middle, one side would be empty: wrong snaps and track
  duration); the drag stops before it.
- `requestCrossfadeMove` (on release): removes the mixes of the moved clips with clips that stay; computes the final
  edge of each affected clip from its full length (removing a mix cuts at the cut point; each overlap is cut in the
  middle); shrinks what needs it → moves with the native move (`requestGroupMove` / `requestClipMove`, which carry the
  internal mixes of the group) → grows what needs it → `requestClipMix` (half/half; dissolve on video, mix on audio).
  One undo step. The VEGAS-style overlap is the native Kdenlive mix geometry, so the project opens in upstream Kdenlive.
- Edge drag (Selection tool, Normal mode, no Auto Ripple, no Ctrl): `crossfadeTrimBegin` on the press keeps the clip
  and its group (the same items as the group resize of `requestItemResize`) as they are. The drag uses the normal trim,
  which stops at the clip in the way; on each step `crossfadeTrimPreview(size, snap)` plans, from the press state, the
  edge of every clip that follows it (aligned edge; on the right also the crossed ones with `groupTrimPush`): up to its
  material, then over the nearest clip as a crossfade (not a grouped clip, no mix on the dragged edge, not into the mix
  at the other end of that clip, never covering it, at least 2 frames). The overlaps go to `root.crossfadePreviews`.
  On release `Track.qml` undoes the preview (`restoreTrimPreview`) and `requestCrossfadeTrim` applies it in one undo
  step: per clip, the clip in the way gives up its half of the overlap, the clip grows to the cut and `requestClipMix`
  extends both back (as `requestCrossfadeMove`). A grouped clip that cannot follow is left as it is; the dragged one
  failing reverts everything. Without overlaps the normal trim is untouched.
- An edge that already has a crossfade (with a clip outside the group) goes the same way, shrinking too: the crossfade
  is the overlap. `requestCrossfadeTrim` removes the mix (the two clips are cut at its cut) and rebuilds it from the
  new overlap with the same transition, cut in the middle; past the other clip there is no crossfade, the clip ends
  where the edge is and the other clip gets its full length back. While `m_crossfadeTrim` is set, the live trim
  (`requestItemResize` without undo) keeps the mix instead of removing it (that removal could not be undone by the
  preview). The QML clamp of the second clip's left edge at the mix cut is skipped, and the right handle of the mix
  (`trimInMixArea`) trims the end of the first clip (`crossfadeTrimBeginMix`) instead of `resizeStartMix`.
  That handle does not trim live: the right edge preview also returns `items` (per clip that follows the edge: its
  drawn end and the overlap left with the clip it crossfaded with), and the handle draws those clips (found with
  `getClipItemById`) and the mixes of their partners (`Clip.previewMix`), so the first clip and its grouped clips
  follow the handle; everything gets its model width back on release.
- Live preview: `crossfadePreview(clipId)` → `root.crossfadePreviews`; `Timeline.qml` draws the overlap with both
  ramps (the clip before fades out, the dragged one fades in) and the duration. A mix the dragged clips already have
  with a clip that stays comes as `{mixClip, trackId, length}` instead: `onCrossfadePreviewsChanged` resizes the mix
  indicator of that clip (`Clip.previewMix`, 0 hides it) to the overlap left, so the mix shrinks while the clip is
  dragged out instead of being carried along until the release; the thumbnails of the first clip (`mixFirst`) stop at
  the overlap left (`Clip.previewMixEnd`), so its end no longer shows a bare strip. `MixShape` (and its loader) are not
  asynchronous: the async shape was redrawn well behind the drag. The right mix handle (`trimInMixArea`, whose
  `mixOut` line marks the end of the clip before) sits at `mixPreviewFrames` while a preview is drawn.
- The X of the drag preview (option `crossfadeOverlapMark`, Timeline settings, default 2): 0 never, 1 only on a new
  overlap, 2 always, also over a crossfade the dragged clips already have (the `mixClip` entries carry `start` for it).
- The transition type and parameters of a mix removed by the drag go to the mix rebuilt between the same clips (or on
  the same side of the moved clip): `TrackModel::setMixAsset` (like `switchMix`, with the parameters; keeps position,
  cut and A/B direction). Audio only has `mix`.
- Fake moves in the Normal mode: `Clip.qml` / `Composition.qml` move the item into `dragContainer` when it gets a fake
  track. Upstream only took it out when the item changed tracks for real (the delegate is recreated); a fake move
  ending on the item's own track (dragged away and back, a refused move) left it there: drawn where the drag left it,
  out of reach of clicks, and on another track after a track insertion. When the fake track goes back to -1 the item
  returns to its track (`trackHolder`).
- A plain drag to another track with nothing to crossfade ends with `endFakeMoveUsual(..., trackId)` given the fake
  track: `getItemMovingTrack` ignores it in the Normal mode, so the clip used to stay on its track in the model while
  the view showed it on the other one. `suggestClipMove` takes the real track as the source of the first crossfade
  step (no fake track yet; -1 sent the group fallback to `requestClipMove` on track -1).
- The drag stops where the first item of the group reaches frame 0 (`suggestClipMove`): fake group moves are not checked
  by the tracks, and a negative fake position means "no fake position", so a misaligned group dragged by a later clip
  sent its first item back to its real position while the others went on.
- With the option on, a mix shows no cut line (`mixCutPos` hidden, no "Cut at" in the tooltip): the crossfade is the
  overlap. The cut stays in the model, in the middle of the overlap (upstream needs it, and the project format too).
- A trim never leaves a clip covered by the clip it crossfades with at its other edge: `requestItemResizeInfo`, the
  group members in `requestItemResize` and `crossfadeTrimPreview`.
- Mixes in the moves and trims (the fuzz test below found these):
  `adjustEdges` passes `hasMix` to `requestResize` (without it the track refused the undo, or the growth back);
  `endFakeGroupMove` now syncs the mixes on undo too (upstream only used it in the Overwrite/Insert modes), and leaves
  alone the mixes of the clips that keep their track; `requestGroupMove` syncs those too (`groupTracksIndependent`);
  `requestItemResize` undoes its mix update if the resize is refused or the group resize aborts; `restoreItemsData`
  syncs the mixes; `syncronizeMixes` moves back to the middle a cut left at or past the end of a shrunk mix; the crossfade
  trim preview keeps two frames of the mix.
- `TimelineModel::checkConsistency` stops at the multitrack: past it the chain goes into the top track, whose mixes were
  reported as unknown compositions. `TimelineController` can be built without a window (tests).
- Cutting inside a crossfade (`TimelineFunctions::processClipCutInMix`, called by `processClipCut`): upstream split the
  clip as usual, which left a piece covered by the other clip (inconsistent track) or was refused. Now the mix is taken
  out, both clips meet at a hard cut, the clip is cut, and the piece next to the other clip gets the crossfade back,
  shortened to its side of the cut (same transition; with less than 2 frames the clips just meet). Two clips can then
  start on the same frame (a piece that is entirely a crossfade), so `TrackModel::checkConsistency` takes the latest
  end of all clips, not the end of the clip that starts last. Done on 2026-11-07, documented on 2026-11-26.
- Tests: `tests/vegascrossfadetest.cpp` (includes Auto Ripple, internal group mixes, drags to another track and edge drags) and
  `tests/vegasdragtest.cpp`, which replays the gestures of `Timeline.qml` and `Track.qml` (suggest on every mouse move,
  `endFakeMove` on release, live trim and preview, with a real `TimelineController`): 150 random sequences of grouping,
  ungrouping and drags, with and without edge drags, checking at each step the distances in the group, what the drop does,
  the clips left alone, overlaps = mixes, undo and redo. Upstream `mixtest` fails at
  one point only with `groupTrimPush` on (it passes with it off); `spacertest` and the others pass.

### Monitor playback speed (patch `monitor-speed`)

- MLT `mlt_producer_prepare_next` keeps the fractional part of the position (`_fraction`); otherwise 1.5x played at
  1x and 0.5x never moved (positions are integers). Integer speeds and rendering are unchanged.
  `mlt_service_get_frame` keeps that fraction across the previous and next frames fetched for `_need_previous_next`
  (yadif deinterlacer): each fetch ran `prepare_next` again and truncated 0.5x/1.5x (found by the MLT CI, PR #1358).
- MLT filter `monitorspeed` (wsola module), attached to the monitor's FilteredConsumer: with `_speed` between 0 and
  `max_speed` (4) and ≠ 1, it fetches the audio of the source frames the video went through and squeezes it into one
  frame: linear resampling (the pitch follows) or WSOLA (`preserve_pitch`). For avformat to deliver the audio of k
  frames at once it sets `producer_consumer_fps` = fps/k on the frame; the tractor passes it on, `transition_mix.c`
  passes it to the b frame and `producer_timewarp.c` scales it by the clip speed.
- The sdl2/rtaudio consumers mute speeds ≠ 1 unless `scrub_audio`: the VideoWidget turns `scrub_audio` on when the
  filter handles the speed, and the consumers play audio marked `monitorspeed_audio` with the normal timing.
- `mlt_consumer.c` read `_speed` as an int (0.5 = pause) and took every step ≠ 1 frame for a seek (a preroll that
  stalled at every frame) → `frame_speed_class`/`position_continues`. The filter empties the audio stack of repeated
  frames (otherwise the consumer played the original audio too). `filter_wsola` (per clip) doesn't start over on the
  position jumps when `producer_consumer_fps` is set.
- Reverse: negative speeds down to −4x (the filter fetches the frames between the position and where it stopped,
  reverses and squeezes them).
- Speed changes: the slider applies its value 120 ms after it stops moving (each change purges and seeks the
  consumer), the seek goes to the next frame in the play direction, and WSOLA is primed with 3 frames when it starts
  over (each change with Pitch used to start with 30–70 ms of silence).
- `producer_avformat.c`: with `producer_consumer_fps` on the frame, the audio seek goes 0.25 s earlier and decodes up
  to the frame (as for the first seek): backwards, audio-only MP3/AAC (M4A) seeks landed up to ~70 ms off and the
  decoder started with garbage.
- `link_swresample.c`: timeline clips are `chain`s with `link_swresample`, which converted frame by frame. With
  `producer_consumer_fps` each fetch brings k frames and the position jumps by k, so it restarted the converter at every
  frame and filled the gap with audio of the next (already fetched) frame → repeated/skipped bits from ~1.5x on, with
  44.1 kHz audio in a 48 kHz project (e.g. OBS recordings). Now it converts everything at once, keeps the converter
  between continuous fetches and returns what comes out; backwards it flushes the converter at each fetch.
- `FilteredConsumer::attach` only works once a producer is connected (before, it fails silently with −1): the
  VideoWidget attaches the filter right after the first `connect` (`m_speedFilterAttached`).
- Kdenlive side: status bar slider (left of the messages), 0–4x in 0.01 steps, "Pitch" box (off by default,
  `monitorSpeedPreservePitch`); option `monitorSpeedSlider` (needs a restart). Play/Space uses `monitorPlaybackSpeed`
  (`Monitor::normalPlaySpeed`); the slider follows `MonitorProxy::speedChanged` (J/L/play); double click = 1x.
  J/L: `Monitor::stepPlaybackSpeed` ±0.25x (±1x beyond ±4x); K (`MonitorManager::slotPause`) goes back to 1x without
  pausing. Negative speeds only show in the label, the slider stays at 0.
- Reverse speed depends on the keyframe interval of the media (upstream MLT too, not Windows-specific): each frame
  backwards is decoded again from its keyframe. 1080p H.264 through a chain at −1x (2026-10-24, Windows): all intra
  25 fps, GOP 50 ~9 fps, GOP 250 ~3.5 fps; a plain producer (no chain) is about twice as fast. Proxies with short GOPs
  avoid it. Test: a scratch program playing a `Mlt::Chain` through `sdl2_audio` + `monitorspeed` and rendering each
  shown frame (as the VideoWidget), printing the consumer position every 0.5 s.
- Known limits: at a cut between clips up to ~speed frames of audio may come from the previous clip. Above 4x (L goes
  to 5.5x and 10x) the audio is muted, as upstream.
- Diagnostics: `MONITORSPEED_LOG=<file>` makes the filter write one line per frame (position, speed, seek, fetched
  frames, requested/received samples, queue).
- Tests: `tools/monitor-speed-test/run.sh` (outside Catavan: frequency steps; one clip, two-track mix, timewarp);
  `consumer.cpp` (the real sdl2 consumer with the SDL "disk" driver); `kdenlive-headless.sh` (Catavan itself: Qt
  offscreen + SDL disk + D-Bus, copied config, own TMPDIR because of the lock file); `continuity.py` (noise source:
  each 20 ms output block is located in the sped-up source, jumps = repeated/skipped audio, which test tones hide);
  `seekacc.cpp` + `seekan.py` (avformat seek accuracy); `record-session.sh` (records a real session). Results:
  continuous in WAV/MP3/M4A/OGG/Opus/FLAC at 1x/1.25x/1.5x/1.75x/2x/3x/4x and −0.5x/−1x/−1.5x/−2x. Gotchas: Catavan
  saves the speed on exit (the next run starts with it), and the clip checker opens an invisible dialog if the media
  doesn't match `kdenlive:file_hash`.

### Timeline mouse wheel and zoom (patches `wheel-zoom`, `zoom-on-cursor`)

- `wheelZoomsTimeline`: wheel = zoom, Ctrl+wheel = scroll (Shift and Alt unchanged). `Timeline.qml::wheelZooms(wheel)`
  decides; used in `zoomByWheel`, in the tracks area and on the ruler.
- Zoom on the cursor: the original `timelinemousezoomonplayhead` is on by default and shown in the settings;
  `Timeline.qml::onTimeScaleChanged` centers on the action cursor (`root.proxy.actionPosition`) when there is one.

### Following the playhead (patch `playhead-follow`)

- Option `scrollReleasesPlayhead`. `Timeline.qml` has `playheadFollowReleased`; `releasePlayheadFollow()` (only while
  playing, `proxy.speed != 0`) is called by `horizontalScroll`, the middle button drag, `onProposeContentPos` of the
  zoom bar, and when `proxy.actionPosition` becomes > -1. `onConsumerPositionChanged` doesn't scroll while released;
  following resumes when `proxy.speed` goes back to 0 (every pause goes through `VideoWidget::setProducerSpeed(0)`).

### Clips with the same speed share a producer (patch `share-speed-producers`)

- Option `shareSpeedProducers`. Upstream opens a `timewarp` producer (an avformat decoder with its frame threads) for
  each clip whose speed is not 1, while 1x clips share one producer per track. A 6 min OBS recording (3840x1080,
  108 Mbps) cut in 109 pieces at 1.1x used up to 20 GB in the application and as much again in the render process,
  and took 34 s to load in melt.
- `ProjectClip::getTimelineProducer(..., pitchMode)`: the clips with the same key (`sharedTimewarpKey`: track,
  playlist A/B, state, audio stream, speed, pitch compensation) get a `cut()` of one producer
  (`m_sharedTimewarpProducers`); `m_timewarpProducers` still maps each clip id to its producer, now possibly the same.
  The pitch compensation is written on the producer by `ClipModel` (`setPitchCompensation`), so it is part of the key:
  `ClipModel::construct` and `refreshProducerFromBin` pass it. A change of speed, pitch or track goes through
  `refreshProducerFromBin`, which moves the clip to the producer of its new key.
- `releaseTimewarpProducer`: a clip leaving a producer removes the bin effects from it (`removeService`) only when no
  other clip uses it; `registerService` (undo) does not plant them again on a producer already in use
  (`EffectStackModel::addService` would duplicate them).
- Loading (`giveMasterAndGetTimelineProducer`): the first clip of a key adopts its master from the project, the next
  ones get a cut of it (their own masters are dropped), so an old project shares after opening and is saved with one
  producer per key. The render file is written from the timeline, so the render shares too.
- Not shared: sequences and playlists (resources handled per producer), time remapping, missing clips.
- Tests: `tests/vegasspeedtest.cpp` (sharing, pitch, track move, deletion with undo, without the option).

### Faster render (patch `render-speed`)

- MLT `filter_avcolour_space.c`: `av_convert_image` converts with the slice threads of libswscale
  (`av_convert_image_threaded`, through `mlt_sws_scale_planes`); the old `sws_scale` path stays as fallback and for
  `yuv422p16`. The output is identical (compared bit by bit on project frames).
- MLT avformat `common.c`: `mlt_sws_cached_context` keeps the initialized swscale contexts per thread (8 per thread,
  most recently used first, freed with the thread). **Windows:** the pthread key destructor runs while the exiting
  thread holds the loader lock, and freeing a context waits for its slice threads, whose exit needs that lock. The
  first pooled thread to expire froze Catavan (closing waited for the pool forever; any later DLL load hung too).
  There the destructor hands the cache to a detached thread, which starts once the lock is released; if it cannot
  be created, the contexts leak. Creating a context and its slice threads for every frame, and for
  every slice of the sliced producer conversion, took a good part of the render time; render workers and
  `mlt_slices` threads live as long as the consumer. `mlt_sws_scale_planes` runs `sws_scale_frame` on AVFrames that
  wrap the caller's planes with a non owning `AVBufferRef`, so the input is not copied and the output is written in
  place. Users: `filter_avcolour_space`, `filter_swscale` (packed progressive images skip the copy of the input and of
  the output lines; the other cases keep the old path) and the producer (`sliced_h_pix_fmt_conv_proc`, and
  `convert_image_rgb` for progressive frames, now threaded).
- MLT `filter_avdeinterlace.c`: a progressive source (`meta.media.progressive` or `progressive` on the original
  producer, as `link_deinterlace` of the xine module checks) keeps the requested format. It used to force `yuv422`,
  so every frame went yuv420p → yuv422 → rgba on the way to qtblend. The direct conversion is not bit identical (no
  intermediate 4:2:2 chroma) but equal to the eye (PSNR 48–52 dB against the old output).
- MLT `producer_avformat.c`: the decoded picture is referenced (`av_frame_clone`) under the locks and converted after
  they are released, so the parallel render workers sharing a producer decode the next frame meanwhile; the image
  cache put stays under `video_mutex` (`cache_image`) because a reset may close the cache. Error concealment keeps a
  reference to the last good decoded picture (`last_good_picture`) and converts it on a decoding failure, instead of a
  deep copy of every converted image (16 MB per 3840x1080 rgba frame).
- Hardware decoding on by default with an NVIDIA card: `Wizard::autoEnableHwDecoding` sets `hwDecoding=nvdec` once,
  when `supportedHWCodecs` (the hardware check of the configuration wizard, run on the first start) has an `_nvenc`
  codec and `hwDecoding` is empty; the hidden flag `hwDecodingAutoChecked` keeps it from coming back after the user
  turns it off in the wizard. Called by `MltConnection` (startup, before `MLT_AVFORMAT_HWACCEL` is set) and after
  `testHwEncoders`. It applies to the editing too (upstream behaviour of the option): every open clip holds an NVDEC
  context; MLT falls back to software decoding when the card cannot decode. VA-API, D3D11 and VideoToolbox are not
  turned on by themselves (not measured).
- `parallelrender` on by default (4 threads, the upstream default count; 8 and 12 were slower). The parallel render file
  was identical to the serial one.
- Measured on the project above (`melt`, 60 s of timeline, NVENC, 4 workers): 110 s → 68 s with these MLT changes
  and hardware decoding (`MLT_AVFORMAT_HWACCEL=cuda`, the `hwDecoding=nvdec` option of the configuration wizard); the
  whole 5:21 video in 4 min 47 s (Catavan with libx264 and one worker: 14.5 min). Encoding (libx264 or NVENC) is not the
  bottleneck; what is left is the queue on the shared decoder and the qtblend compositing.
- Memory of the whole render (same project, 3840x1080 sources, 1080p output, NVENC); before these changes
  `catavan --render` peaked at 661 MB:

  | Workers | Decoding | Time | Peak RAM (render process) | Peak VRAM |
  |---|---|---|---|---|
  | 1 | NVDEC | 11:02 | 2.6 GB | 1.5 GB |
  | 2 | NVDEC | 5:14 | 3.3 GB | 1.5 GB |
  | 4 | NVDEC | 4:43 | 3.5 GB | 1.5 GB |
  | 4 | CPU | 6:38 | 2.8 GB | 0.2 GB (NVENC only) |

  Catavan itself, with the project open, adds about 2 GB. Memory grows with the worker count and the source
  resolution (a 3840x1080 rgba image is 16 MB): 8 GB of RAM is the minimum and 16 GB is recommended for such sources.
- Testing with `melt` from a shell: set `LC_NUMERIC=C`. With a locale that uses a decimal comma (pt_BR) the `1.1:`
  of a timewarp resource is read as 1, and the clips play at the wrong speed (Catavan sets `LC_NUMERIC=C` itself).

### Grouped clips change tracks by kind (patch `group-tracks`)

- Option `groupTracksIndependent`. Upstream moves the other kind of a group in mirror (video down one track = audio
  up one track, symmetric around the middle), which also blocks a move when the mirrored track does not exist (V2 →
  V1 with the audio on A1). Now the clips of the dragged clip's kind move by the same number of tracks and the
  other kind keeps its tracks (an audio/video pair is independent; a selection of video clips still moves together).
- Where the mirror delta was computed: `requestFakeGroupMove` (drag preview), `requestGroupMove` (its destination
  check and the deltas; the "audio up needs a video track" check is skipped) and `TimelineController::endFakeGroupMove`.
  Upstream's Meta modifier (`moveMirrorTracks` false: only the dragged item changes track) is unchanged.
- Tests: `tests/vegasgrouptest.cpp` (real move with undo, fake move, without the option). Upstream `modeltest` fails
  only in "Creation and movement of AV groups" (it checks the mirror) with the option on; it passes with it off.

### Mirroring in Transform (patch `transform-mirror`)

- Option `transformMirror`: in the Transform effect (`qtblend` filter), Size W / H accept negative values. A negative
  width mirrors the image horizontally, a negative height vertically; the rect keeps its position and absolute size
  (the sign is only a mirror flag). Keyframes between +w and -w pass through 0, so the image folds over.
- MLT `filter_qtblend.cpp`: the sign of `rect.w` / `rect.h` becomes `mirrorX` / `mirrorY` and the rect uses the
  absolute size; the mirror (translate + scale −1 inside the rect) comes after the rotation and before fitting the
  image to the rect, so a mirrored image rotates like any other. A mirror forces the painting path (`hasAlpha`), also
  for a full frame rect. Upstream had no meaning for a negative size (the image went out of the frame), so this is
  always on in MLT; the option only gates the UI. The `qtblend` transition (Composite and transform) is unchanged.
- `GeometryWidget::setMirrorable` (set by `KeyframeContainer` for `qtblend` with the option): the size spin boxes
  allow negative values; alignment, fit, size %, aspect ratio lock and the rotation anchor use the absolute size
  (`boxWidth`/`boxHeight`) and keep the sign (`withMirror`).
- Monitor: `Monitor::setUpEffectGeometry` gives the scene the rect with its absolute size. A rect dragged in the
  monitor comes back without sign: `GeometryWidget::slotUpdateGeometryRect` and
  `KeyframeContainer::slotUpdateKeyframesFromMonitor` (for the `RotatedRectHelper` path) put the current sign back.
- Tested: `melt` with an asymmetric image, `rect` with -w, -h, a full frame -w rect and a rotated -w rect.

### Stable waveform while trimming (patch `waveform-trim`)

- Upstream drew the waveform by splitting the span [in, out] of each chunk into `round(length * pixels per source
  frame)` columns, and `ClipAudioThumbs.qml` rounded the in/out points to whole source frames. With a speed other than
  1 the ratio is not exact, so every frame of an edge drag moved the column boundaries of the whole clip (the peaks
  "danced"), and the rounded in point made the waveform jump on the left edge. A simulation of both algorithms
  (speeds 0.75 to 1.5) gave 12 % to 90 % of the visible columns changing per dragged frame; none now.
- Now `ClipAudioThumbs.qml` passes exact (fractional) source frames and `TimelineWaveform::compute` anchors pixel x
  to the source points [in * 5 + x * pointsPerPixel, in * 5 + (x + 1) * pointsPerPixel) (5 = points per frame), so
  an edge drag only adds or removes columns at the end. Zoomed in (one point or less per pixel) the path drawing is
  unchanged, shifted by the fraction of the in point.

### Waveform in sync with playback (patch `waveform-sync`)

- MLT (`producer_avformat`) subtracts the first video timestamp from the audio timestamps when the clip has video, so
  frame 0 plays the audio found where the video starts. The libav levels generator read the audio stream from its own
  start: a phone recording whose video starts 0.2 s after its audio had its waveform drawn 0.2 s late, and two
  recordings aligned by their waveforms played out of sync (measured by cross-correlating the MLT output with the
  decoded stream: -200.0 ms for the phone file, -0.1 ms for the OBS file).
- `generateLibav` now takes the clip's `video_index` and drops the audio before the video start. An audio stream
  starting after the video still goes to the MLT generator, as upstream: MLT does not insert the exact silence there
  (a 0.2 s delay plays 0.072 s early) and the MLT generator reads it the same way. Without video nothing changes.
- The cache file name became `<hash>_<stream>_<fps>_audio2.dat`, so waveforms cached with the old start are computed
  again.
- Test: `audiolevelstasktest`, "levels start where MLT starts the clip" (files made with ffmpeg; the loudest frame of
  the levels is compared with the frame where MLT plays the click).

### Free track layout (patch `track-layout`)

- Option `freeTrackLayout` (on by default). The tracks are shown in their real MLT order (`SortRole` uses the
  "split" sort, `getTrackPosition`), whatever `audiotracksbelow` says; the Split / Mixed audio tracks view actions
  are disabled while it is on, and switching it resets the view (`MainWindow::updateConfiguration`).
- Add Track lists every track as the reference, audio or video (`TrackDialog::buildCombo`); an audio+video pair puts
  its audio track right below the new video track (`addTracksAtPosition`). Move Track Up/Down swaps with the adjacent
  track of any kind (`TimelineModel::getMoveTrackTarget`, used by `requestTrackMove` and `canMoveTrackUp/Down`).
  Video compositing does not care: each video track composites over track 0 (`buildTrackCompositing`).
- Dropping an audio/video bin clip on a video track (plain drop, no targets: `freeLayoutDropStreams` ≥ 0):
  `TimelineModel::freeLayoutAudioTracks` walks the audio tracks right below the video track, up to the next video
  track, and takes them in order for streams 1, 2, ..., skipping locked tracks and tracks with a clip in the way
  (`isAvailable` over the clip's span; in the Insert/Overwrite modes every unlocked track is used). On the final drop
  the missing tracks are created below that block of audio tracks (right below the video track when there is none),
  without the upstream "create tracks?" dialog (`clipAudioStreamInfo` reports enough tracks for a video track).
- Drag preview with temporary tracks (as in Vegas, single clip drops): `Timeline.qml` creates the preview with
  `TimelineController::insertDropPreview(track, insertPos, planFrame, binId, pushing)`: the plan
  (`TimelineModel::freeLayoutPlan`) is computed at the frame under the mouse (after `freeLayoutPushPosition` for the
  pushing drop, whose preview sits at the end of the timeline), the missing tracks are created for real outside the
  undo stack (their undo kept in `m_dropPreviewUndo`), and the preview clip is inserted on exactly those tracks
  (`setForcedFreeLayoutTracks`). On every move `dropPreviewNeedsRebuild` recomputes the plan, ignoring the preview's
  own clips and tracks, and the preview is recreated when it changes (as on a track change). Hovering a temporary
  track keeps the drop on its video track (`isDropPreviewTrack`), otherwise the preview would flicker.
  The pushing preview is inserted at the end of the timeline and a fake move on the same track only sets
  `fakePosition` (`fakeTrackId` stays -1): `Clip.qml` culls and places the clip with `displayStart` (fake position
  when set, else `modelStart`), otherwise the preview was hidden as soon as the timeline was longer than the view.
  The temporary tracks are shown as new tracks: `TimelineController::dropPreviewTrackIds` (property, signal
  `dropPreviewTracksChanged`) makes their background and header grey (`newTrackColor` / `newTrackTint` in
  `Timeline.qml`, state `newTrack` in `TrackHead.qml`) with the text "New track".
- Dragging an audio/video clip over an audio track drops it on the video track above that audio block, as if dropped
  there (`TimelineController::freeLayoutDropTrack`, used by `Timeline.qml` on enter and on every move): the video and
  all its audio streams stay together instead of the upstream mirror (first stream on the hovered track, video on the
  mirrored video track, other streams ignored). Audio-only drops (`A` prefix) and an audio track with no video track
  above keep the upstream behavior.
  `clearDropPreviewTracks` removes them (and anything left on them): after the preview deletion on a track change,
  when leaving the timeline by the top or bottom, before the final insertion (`processDrop`), and in
  `insertDroppedClipPushing`. The final drop then creates its tracks again, with undo.
  `requestClipInsertion` handles that case in its own branch (video part, then one audio clip per stream, one
  AVSplit group, track creation in the same undo step); upstream mirror tracks are not used.
- Pushing drop (`insertClipPushing`): the drop position comes from the video track only (inside a clip → after it);
  then an audio track is skipped only if a clip crosses that position. Clips starting at or after it are pushed with
  the video, so dropping inside a clip that has its audio below puts the new audio on the same track.
- Drops on an audio track, audio-only / video-only drops and the three-point editing with targets are unchanged.
- Tests: `tests/vegastracklayouttest.cpp` (one stream, busy tracks, pushing drop, moving tracks across kinds, a
  generated file with four audio streams, option off). `checkConsistency` refuses an AVSplit group with more than two
  clips; upstream groups a multi-stream drop the same way (checked), so the four streams case does not call it.
- Copy/paste: the clipboard stores track positions (`track`, `mirrorTrack`, `masterTrack`, `masterAudioTrack`) and the
  paste assumes all audio tracks are below the video tracks: the span of the video positions is the number of video
  tracks needed, an audio position is an index in the audio tracks. With audio tracks between video tracks, copying
  clips of V1 and V2 asked for three video tracks ("Not enough tracks to paste clipboard"). The copy and the paste
  (and the group JSON of the copy, `GroupsModel::toJson(roots)`) use `TimelineModel::getClipboardTrackPosition` instead: the position the track would have with the audio tracks
  below (audio: index among the audio tracks; video: audio count + index among the video tracks), the same number as
  `getTrackPosition` in the upstream layout. Not behind the option: it changes nothing in that layout. Test:
  `tests/vegaspastetest.cpp`.
- Upstream `modeltest` with the option on also fails where it checks the classic layout on purpose: an audio+video
  track pair inserted with the audio below all video tracks (lines 214-221) and a track move refused across kinds
  (line 258); both pass with the option off. `vegasgrouptest` turns the option off (written for the classic layout).

### Default layout (patch `default-layout`)

- `data/layouts/editing.json` (the layout loaded when there is no saved layout) has two areas on top: media + Library
  | Project Monitor + Clip Monitor + Speech Editor + Notes. The middle area became an empty KDDockWidgets placeholder
  (no `guestId`) so the indexes of the other items don't change.

### Cached timeline colors (patch `timeline-color-cache`)

`TimelineController` colour getters (`groupColor`, `selectionColor`, `videoColor`…) used to build a new `KColorScheme`
on every call. The clip delegates read `groupColor`/`selectionColor` whenever a clip's selection changes, and dropping a
dragged clip clears the selection of every clip (`requestSpacerEndOperation` → `requestClearSelection`): on a project
with 500+ clips this took about 2 s, ~95 % of it inside the `KColorScheme` constructor (sampled with gdb). The scheme is
now cached in `colorScheme()`, keyed by `QPalette::cacheKey()` and the colour group, so a theme change rebuilds it. The
same cost exists upstream.

The Auto Ripple drag (and its plain move to another track) moves the clip and everything after it on each mouse move.
On a big project the mouse sends moves faster than they are computed, and the queue made the clips arrive seconds after
the mouse stopped (11 s after a long slow drag). `tracksArea.onPositionChanged` now stores a copy of the event in
`pendingDragMove` and computes it with `Qt.callLater(flushDragMove)`, so only the last move of each event loop pass runs
(`dragMove`); `onReleased` computes a pending move first, `onCanceled` drops it. This part lives in Timeline.qml (patch
`auto-ripple`).

Snapping during those fake drags: `suggestClipMove` used to leave the moved items at their real place in the snap model
(upstream ignores them only for real moves; `ignored_pts` holds their fake place). Their original edges attracted the
drag, so a clip dragged with many clips after it snapped to where its followers were instead of to its neighbor, mostly
zoomed out (larger snap distance). With `fakeMove` their real points are now ignored around `getBestSnapPos` (patch
`crossfade`; test "Auto Ripple drag back next to the clip before snaps…" in `vegascrossfadetest`).

### Faster zoom on cut projects (patch `zoom-speed`)

A zoom step updated every clip of the project: `timeScale` was bound to `timeline.scaleFactor` for all of them, and
`Clip.onTimeScaleChanged` sets `x`/`width`, which re-evaluates dozens of child bindings. On a cut recording (723 clip
items) that was ~160 ms of main thread per step (QML profiler: 34,704 handler runs for 48 steps), most of it for clips
off screen. `Clip.timeScale` now follows the zoom through `Binding on timeScale { when: visible; restoreMode:
RestoreNone }`: a hidden clip keeps its last zoom and catches up when it shows (`onTimeScaleChanged` places it from
`displayStart`). The value reads `scaleFactor` only when visible (a Binding evaluates its value even when inactive), and
a clip created hidden turns its initial binding into a plain value in `Component.onCompleted`. Checked offscreen with a
temporary timer comparing every visible clip's `x`/`width` with `displayStart`/`clipDuration × scaleFactor` during
zoom loops (14,526 checks, no mismatch). Anything reading the geometry of a hidden clip gets its last zoom.

`displayStart` is the fake position of the current drag (`fakeStart`), else `modelStart`. It once read the
`fakePosition` role directly, but several ends of a drag (upstream code: the spacer end, the end of a fake move in the
Insert/Overwrite modes) clear the fake position in the model without notifying it, so the role kept the last drag
position. Upstream placed clips on zoom from `modelStart` and never noticed; with `displayStart`, a zoom or the clip
coming into view drew it where an Auto Ripple drag had left it: it looked cut, with a gap, but played in place, and a
new drag fixed it. Now `fakeStart` follows `fakePosition` and is reset by any change of `modelStart` (a real move ends
the drag for the clip), and `requestSpacerEndOperation` clears and notifies the fake state of every moved item.

`ClipThumbs.qml` (in/out and in-frame modes) shows no thumbnail on a piece narrower than one thumbnail, and only one up
to two thumbnails wide: hundreds of small pieces each loaded and drew a cropped thumbnail. Measured on the same project,
zooming in and out over a zoomed-in range: main thread 6.2 s → 3.7 s, thumbnail loader thread 2.0 s → ~0 (both
changes together; with only the visible-clip binding, the thumbnail rule adds little once the thumbnails are cached).
The rule is the option `thumbsOnWideClipsOnly` (group `timeline`, default on), switched in the menu of the timeline
toolbar's video thumbnails button (now a split button, action `video_thumbs_wide_clips_only`); off restores the
inherited rule (two thumbnails above one thumbnail width, otherwise one). `ClipThumbs.qml` reads it as
`K.KdenliveSettings.thumbsOnWideClipsOnly`, so switching it updates the timeline at once.

To profile QML again: add `QQmlDebuggingEnabler::enableDebugging(true)` at the start of `main()` (temporarily), run
with `-qmljsdebugger=port:N` and `qmlprofiler --interactive -a localhost -p N`; drive the zoom through D-Bus
(`activateAction view_zoom_in/view_zoom_out`). Run such instances with their own `TMPDIR`: the `catavanlock` crash
marker lives in the temp folder and a killed instance makes the next start show the crash recovery screen.

### Speed ramp (patch `speed-ramp`)

Clip menu > Speed Ramp…: the speed goes in a straight line from a start value to an end value (10% to 1000%), with the
pitch algorithm of the speed dialog (none, Rubberband, WSOLA). Kdenlive's Time Remap only has constant speeds between
keyframes and Rubberband on/off; MLT's `speed_map` would do a true ramp but the rest of Kdenlive (resize, the Time Remap
dialog, thumbnails) only knows `time_map`, so the ramp is a `time_map` with a keyframe every few frames (at most ~200,
`TimelineFunctions::speedRampMap`).

- The content is kept: duration = content × 2 / (start + end), content = what the clip plays now (its in/out, or through
  its time remap: `speedRampContent`), so a new ramp on a ramped clip plays the same frames. The curve is scaled so that
  rounding the duration to whole frames doesn't change the content.
- `TimelineFunctions::requestSpeedRamp`: enables the time remap on the clip and its A/V partner, resizes them (with
  `rippleResize` when "Move the following clips" is checked, default = Auto Ripple; otherwise the room after the clip
  must be free), then sets `time_map`, `pitch`, `pitch_method` and `catavan_ramp` ("start;end", read back by the dialog)
  on both links. The undo/redo lambdas look the link up each time: undoing the time remap rebuilds the chain. Refused for
  clips with a speed change (as Time Remap) and for images, colors and titles.
- `ClipModel::refreshProducerFromBin` and `useTimeRemapProducer` carry `pitch_method` and `catavan_ramp` with the other
  remap properties. Remove Ramp in the dialog is Kdenlive's time remap removal (back to the input duration, no ripple).
- MLT `link_timeremap`: `pitch_method=wsola` selects the `wsola` filter (fallback rbpitch), with speed = labeled
  frequency / source frequency, then the resampler converts to the requested frequency. Checked with melt on a 440 Hz
  tone ramped 100% → 20% (10 s → 16.68 s): WSOLA and Rubberband stay at 440 Hz, without compensation the pitch falls to
  ~108 Hz at the end, no dropouts.
- A time map read through a link that hasn't played has no profile, and clock times then parse wrong: read it through
  `Mlt::Properties` with the project profile, as `TimeRemap` does (`speedRampSourceAt`).
- Test: `vegasspeedramptest` (ramp, content kept, speed at start/middle/end, ripple, no room, undo/redo, ramp over a
  ramp, speed-up, refusal with a speed change).

### Volume curves (patch `volume-curves`)

Option `volumeCurves`; `showVolumeCurves` is the state of Show Volume Curves (`show_volume_curves`, Sequence menu, V with
`vegasShortcuts`, which moved the clip zone insertion to Shift+V). As Vegas' volume envelopes, on audio tracks only.

- Storage: the Kdenlive "Volume" effect (`volume`, keyframed `level` in dB) of the track, marked with
  `kdenlive:catavan_volume_curve=1` (`EffectStackModel::volumeCurveProperty`, `volumeCurveEffect()`). Upstream Kdenlive
  sees a normal keyframed track effect and plays it. Not an internal filter (`internal_added`): the upstream mixer
  takes any internal `volume` filter of the track as its fader.
- Order: the curve is the last effect of the track (`doAppendEffect` moves it after an effect added to a track, in the
  same undo step). The mixer filters (fader, balance, level meter) are internal and always after the track effects, so
  the chain is: clip effects and fades → crossfades (track mix) → track effects → curve → mixer fader → meter. The
  fader is also a gain, so its place relative to the curve does not change the sound.
- Range: the curve is in timeline frames and covers the whole timeline: the effect gets in 0 and out 2^24 - 1, and
  `adjustStackLength` skips it (upstream resizes track effect keyframes to the track duration, which would move or drop
  points after the last clip). Whether the points follow moved clips is the option below.
- Interpolation: MLT interpolates `level` in dB with the keyframe type of each point (the segment that starts there).
  Default `mlt_keyframe_quadratic_in_out` (`f`), as Vegas' smooth fade; the menu also has Linear, Fast (cubic out),
  Slow (cubic in) and Hold (discrete). Upstream `KeyframeModel::convertFromMltType` read the quadratic in-out as linear
  and wrote it back so: `KeyframeType::QuadraticInOut` was added.
- `TimelineFunctions::volumeCurvePoints` / `volumeCurveAnim` / `volumeCurveValue(s)` read and write the animation
  through `Mlt::Properties` with the project profile; `setVolumeCurve` creates the effect when missing, removes it with
  an empty curve and sets `level` with undo (`previous` gives the curve before a live drag). After setting `level` the
  keyframe model of the effect is refreshed (the effect panel shows the same keyframes).
- View: `TimelineModel::VolumeCurveRole` (track) gives the animation to `Track.qml`, also when the effect panel edits it
  (`TrackModel::connectVolumeCurve`). The layer draws only the visible part (a `Canvas` at `scrollView.contentX`),
  sampling the curve as MLT plays it every 2 pixels (`TimelineController::volumeCurveSamples`, parsed once per paint).
  Vertical scale (`volumeCurveHeight` / `volumeCurveDb`): 0 dB in the middle; above, linear in dB up to +6 dB at the
  top; below, height = 0.5 × √amplitude (-6 dB at 35%, -12 dB at 25%, -20 dB at 16%, silence at the bottom). A taller
  track gives more precision. The line is 3 px green (#378a00) with a black edge, nothing filled below it (the grouped clips have a blue border). The points are not rebuilt while one is dragged (the delegate holding the
  mouse would be destroyed): `dragVolumeCurvePoint` changes the curve without undo and keeps the frame between the
  neighbors, `endVolumeCurveDrag` pushes one undo step from the curve saved by `beginVolumeCurveDrag`. Shift keeps the
  frame, Ctrl the gain; the gain is shown next to the cursor (`valueLabel`).
- Clicks on the line: the clip under the mouse gets the hover, and with it the drag proxy of `Timeline.qml`, which sits
  above the tracks and takes the presses (a full-size MouseArea of the curve, below it, almost never got them). So a
  passive `HoverHandler` finds the line (4 px) and puts a small hover-enabled MouseArea (`lineGrab`, 30 × 8 px) on
  the line under the mouse: as the points, it takes the hover from the clip (whose `onExited` ends the drag proxy) and
  gets both buttons. Only right on the line: 0 dB is the middle of the track, where the clips are grabbed (an 8 px
  tolerance made the audio clips hard to drag). Leaving the line over a clip calls `root.regainFocus`, so the clip
  gets the drag proxy back at once. There: double click adds a point (`addVolumeCurvePoint`, on the line, the sound does not change
  until it is dragged), right click opens the menu (`showVolumeCurveMenu`, a QMenu), a drag moves the whole line when
  the curve has no point or one (`dragVolumeCurveLevel`: a single point at frame 0, as Vegas). A drag that created the
  curve without undo is taken out and created again with undo in `endVolumeCurveDrag` (one undo step).
- The menus open on the click (after the release, `Qt.callLater`): a QMenu opened in `onPressed` took the release, the
  MouseArea stayed pressed for good and the line of that track no longer took the clicks.
- Lock Volume Points to Clips (`volumeCurvesFollowClips`, default on; action `volume_curves_follow_clips` in the
  Sequence menu and on the timeline toolbar, visible only with the curves), as Vegas' Lock Envelopes to Events. No
  timeline operation knows about the curves: `Core::pushUndo(undo, redo, text)`, which every step of the timeline goes
  through, calls `TimelineFunctions::volumeCurvesFollowClips` with the step's lambdas. It compares the clips of the
  audio tracks with `TimelineModel::catavanClipPlaces` (id → track, position, in, playtime, speed at the last step),
  moves the points of each clip by how far its content moved on its track (position change minus the change of the
  in point, so a trim of the start moves nothing) and adds the curve change to the same step (after it on redo,
  before it on undo). Both lambdas take the places again after running, so undo and redo leave them right; the first
  places are taken in `MainWindow::connectTimeline`. Rules: a point belongs to the clip under it (its end frame
  counts, for the points of a fade out); a point in a gap moves with the clip after it when the clip before moved by
  as much (a ripple) or was deleted, and goes if it lands before the end of the clips now before that clip (the gap
  was cut); points of a deleted clip, or that end up out of their trimmed clip, are removed only when other clips of
  the track moved (a ripple); a clip that changed track leaves its points (moving them would change the level of
  the whole other track before its first point); a moved point replaces one that stayed on the same frame.
  Steps pushed as a `QUndoCommand` (`Core::pushUndo(QUndoCommand *)`) are not followed. The computation is
  `volumeCurvesFollowed(timeline, before, after)` (pure, the new animation of each curve that changes).
- Drag preview: a clip drag moves the clip without undo (normal drag) or to a fake place (crossfade drag and the
  Auto Ripple drag, which is a spacer operation of the `tracksArea`: `suggestItemMove(..., fake)` /
  `suggestCrossfadeMove`), so no step runs until the release. At each step of the drag (`dragProxyArea` `moveItem`,
  and `tracksArea` for the ripple and its plain move to another track, `root.previewVolumeCurves()`) `Timeline.qml` calls
  `TimelineController::previewVolumeCurves`: `volumeCurvesFollowed` from the places of the last step to
  `TimelineFunctions::clipPlaces(timeline, true)` (fake places included) gives the curves shown meanwhile
  (`m_volumeCurvePreview`, read by `volumeCurvePoints` / `volumeCurveSamples` / `volumeCurveHeightAt` through
  `shownVolumeCurve`); signal `volumeCurvePreviewChanged(tid, active)`. While previewing, `Track.qml` hides the point
  items and the canvas draws the points (rebuilding hundreds of items at each mouse move would be slow). The release
  (or a cancel) calls `clearVolumeCurvePreview` after the final move, whose undo step moved the points for good.
- Speed: each change of a curve sets `level`, and `AssetParameterModel::internalSetParameter` rebuilds the keyframe
  model (`KeyframeModel::parseAnimProperty`). Upstream removed and added the keyframes one by one, each chaining its
  undo to the previous ones (copies of a growing `std::function` chain: quadratic), and `removeKeyframe` and the delete
  lambda serialized the whole animation four times per keyframe for `qDebug` (evaluated even when not printed). With
  a 437 point curve, the move of one clip took 2.3 s. `parseAnimProperty` now clears the list directly (as
  `removeAllKeyframes`, the first keyframe stays, one remove-rows signal) and gives each keyframe a fresh undo that
  is dropped (it had none before either); the debug serializations are gone: 26 ms. This speeds every effect with
  many keyframes.
- Test: `tests/vegasvolumecurvetest.cpp` (points and types, quadratic in-out values, effect created last and removed
  with undo, another effect goes before the curve, a shorter track keeps the points, video tracks refused; the points
  follow a moved clip, a ripple of two clips with the gap between them, a deleted clip pulled over, and stay with the
  option off; the drag preview changes nothing and equals the release, also from a fake place; three changes of a
  500 point curve under 1.5 s).

### Word-level transcription for AI agents (`data/scripts/catavan-ai/`, in progress)

Goal: let an AI agent (Claude Code, Codex) edit a project through the transcript. Independent from the inherited
Kdenlive speech feature (`src/pythoninterfaces/`, `openai-whisper` in a venv under the app data folder), which stays
untouched.

- `transcribe.py MEDIA` runs WhisperX (faster-whisper + wav2vec2 alignment) and writes `<media>.words.json` (word ID,
  start, end, confidence, loudness relative to the median word in dB, `estimated` when the aligner gave no time and it
  was interpolated) and `<media>.txt` (one sentence per line as `[first-last] text`, pauses ≥ 0.7 s marked, no
  timestamps: ~3k tokens for 8 minutes of speech). Times are always source-file time, so timeline cuts and speed never
  desynchronize the transcript. All the files made from a media (`.words.json`, `.txt`, `.pauses.txt`, `.cuts.json`,
  their `.old` copies) go into a `transcripts/` folder next to it (`retakes.in_folder`, `CatavanPauses::inAiFolder`),
  not loose among the media; if the media folder is not writable, into `<data>/transcripts/<sha1>/`. Files of older
  versions next to the media are moved into `transcripts/` the first time they are looked up
  (`retakes.move_into_folder`, `CatavanPauses::moveIntoAiFolder`: `transcriptPath()`, `output_base()`, the agent's
  `Transcripts.get`); where the folder can't be written they stay and are still read there.
- Audio track: `--list-tracks` prints every audio stream with its mean volume (one decode pass; the `volumedetect`
  instances are named `volumedetect@tN` because ffmpeg prints the reports in no fixed order). `--audio-track 1,3`
  mixes tracks. Without it the script only proceeds alone when exactly one track has sound; otherwise exit code 2.
- AI data folder (`--data-dir`, default `$CATAVAN_AI_DATA` or `~/.local/share/catavan/ai`): `HF_HOME`, `TORCH_HOME`,
  `XDG_CACHE_HOME`, `PIP_CACHE_DIR`, `UV_CACHE_DIR`, `NLTK_DATA` point inside it. The script sets `umask 022` and
  removes group write from the NLTK folder: NLTK refuses to read or download into group-writable folders, and the
  aligner needs its `punkt_tab` sentence splitter.
- Environment: `uv` (static binary) installs a managed Python 3.12 (WhisperX/torch don't support the 3.14 of current
  distributions) and `uv pip install whisperx` into `<data>/envs/whisperx` (~7 GB with CUDA torch).
- Device `auto` uses CUDA when torch sees it (default model `large-v3-turbo`, float16) and the CPU otherwise (`medium`,
  int8). Measured: 8:25 of speech in 36 s on the GPU.
- GPU check (`gpu_status`, used by `pick_device` and `--check`): a CUDA card is used only if this torch build has
  kernels for its compute capability (the cu128 build starts at sm_70: GeForce 20 series and later; GTX 10 and older
  fall to the CPU instead of failing mid-run) and it has at least `MIN_GPU_GB` (1.9). AI Setup names a card it cannot
  use (`gpu_unsupported`).
- Vulkan (`--device vulkan`, or `auto` when CUDA is not usable): whisper.cpp (`whisper-cli`, built with
  `GGML_VULKAN`, static, installed next to `catavan`; `CatavanAiSetup::whisperCli()` passes it as `--whisper-cli`) runs
  the recognition on Intel, AMD (integrated included) and older NVIDIA GPUs. `vulkan_devices` lists them by running
  whisper-cli on an empty model file (it prints its devices, then fails on the bad magic); software renderers are not
  listed. The audio is fed as WhisperX feeds faster-whisper: `speech_chunks` (pyannote voice detection on the CPU,
  merged into ≤ 30 s chunks), one WAV per chunk, one whisper-cli run for all (`-nt -bs 5 -mc 0`), one segment per
  chunk, then the usual wav2vec2 alignment (CUDA if usable, else CPU). Fed the whole file, whisper.cpp (with or without
  its own voice detection) dropped the repetitions the retake detection needs, and its token times are unusable with
  its voice detection on. Models: quantized ggml (`WHISPERCPP_MODELS`, large-v3-turbo q5_0 by default), downloaded to
  `<data>/cache/whispercpp/`. A failing model retries with `small` (cards with 1-2 GB), then the CPU unless Vulkan was
  asked for. Measured on 14:52 (RTX 2060 through Vulkan): 82 s with CUDA alignment, 4:17 with CPU alignment; 92 % of
  the words equal to WhisperX on CUDA, 16 retakes found against 20.
- `setup_env.sh` installs the CUDA build of torch (PyPI, ~7 GB) only when `nvidia-smi` reports compute capability
  7.0 or later; otherwise `--torch-backend cpu` (2.5 GB in all): with Vulkan, torch only runs the voice detection and
  the alignment. Measured as a new notebook would (CPU torch, Vulkan, language detected, models downloaded on first
  use): 14:52 in 5:26.
- Resources folder (`aiResourcesDir`, AI Setup > AI agents): the user's collection of music, sound effects, images
  and videos. `Prepare Folder for AI Agents` passes it to `catavan_agent.py init --resources`, which names it in
  AGENTS.md (`{{RESOURCES}}`). `catavan_agent.py resources DIR` prints a summary by subfolder; with words, the files
  whose path has them all (case and accents ignored, `--kind audio|video|image`), with durations (ffprobe when found).
- Building whisper-cli: `./build.sh whisper` (part of the default build; skipped with a note without `glslc`); the
  Flatpak builds it as the `whisper-cpp` module (with `spirv-headers`, build-time only), the AppImage collects it, the
  Windows package copies it and leaves out `vulkan-1.dll` (the driver's loader must be used). Needs at build time the
  Vulkan headers, `glslc` (shaderc) and SPIRV-Headers (setup.sh installs them); at run time only the Vulkan loader of
  the graphics driver.
- Blocks and queue: the audio is transcribed in blocks of ~5 min (`audio_blocks`, each cut at the quietest half second
  within 20 s of its target), one model load for all. When a block runs out of GPU memory (shared with the editor's
  own decoding: 6 GB cards fail with batch 16; pyannote reports it as a `MemoryError` "batch_size (32) is probably too
  large"), only that block is retried one level lower (`GPU_LEVELS`: float16 batches 16/8/4, then int8_float16 with
  the voice detection on the CPU, batches 4/2/1); the level stays for later blocks. Only past the last level, and in
  auto mode, do the remaining blocks go to the CPU. Alignment falls back to the CPU on its own. Each retry starts
  outside the `except` block, or the traceback keeps the failed model in GPU memory. Measured with 3.4 GB of the 6 GB
  held by another process: 14:52 in 6:40 on the GPU (int8, batch 2) against 14:51 on the CPU.
- Glossary files (`--glossary`, one term per line, `wrong -> right` keeps the right side) feed Whisper's initial prompt
  and hotwords.
- Progress on stdout as `progress <pct> <stage>`, then `done <words.json>`; errors on stderr.
- Pauses (`pauses.py`) are found on the audio in 10 ms frames, not in the gaps between words: the aligner often
  stretches a word over the silence next to it, so a real pause may have no gap at all. Speech = frames above the
  median voice peak − 15 dB (runs shorter than 50 ms — clicks — ignored); each stretch between speech runs is trimmed
  at both ends while still above the silence level, `voice − silence_db` (`--silence-db`, default 24, kept in
  `levels.silence_below_voice`; clamped between room tone + 3 dB and the speech level), which leaves word tails and
  attacks out. Speech-level runs ≥ 0.25 s that words cover less than 20 % are listed as `sound`. Words only name the
  pause's neighbours (a word that starts more than 0.1 s before the pause belongs before it even when the aligner
  stretched its end into the pause). Pieces ≥ 0.2 s are written to `<media>.pauses.txt` (one line per pause: ID `pN`,
  start, duration, length micro/short/medium/long at 0.3/0.7/1.5 s, content, position, word IDs around it, 3 words of
  context) and to the `pauses` array of the JSON. Content: `silence` (nothing above room tone + 6 dB), `breath` (quiet activity, less than
  1 s or less than half the pause), `silence+breath` (same in a pause ≥ 1.5 s), `sound` (the speech-level runs above,
  or quiet activity filling most of the pause: laugh, filler, music, background noise or missed speech). Room tone is the 10th percentile of the frames above -100 dB: a noise gate (OBS)
  drops the signal to digital silence between phrases, which would otherwise pull the estimate to -180 dB. 30 ms at
  each end of a pause are ignored when looking for breaths. `--pauses-only` keeps the `silence_db` of the transcript
  unless `--silence-db` is given. The `.txt` marks pauses
  ≥ 0.7 s and sounds ≥ 0.3 s inline with their ID, e.g. `(p14 20.2s silence+breath)`. `--pauses-only` recomputes
  them from an existing transcript in about a second (no speech recognition), to tune thresholds.
- Retakes (`retakes.py`, standard library only): `<media>.cuts.json` next to the transcript holds suggested cuts by
  word IDs (`from`, `to`) with their source times (`start` = first word, or the end of a pause right before it; `end` =
  start of the next word, or the end of the pause before it, so the hesitation goes with the cut), `kind`, `source`
  (`auto` / `agent`) and `reason`. The detector (run by every `write_outputs`, i.e. also `--pauses-only`, and by
  `catavan-agent cuts detect`) looks for a restart: a word after a strong break (pause >= 0.25 s, sentence end,
  `...`) that repeats words of a stretch starting at most 60 words / 45 s before at a weak break (comma allowed). At
  least 3 repeated words with one of 4+ letters, or 1-2 when the stretch trails off with `...` and has <= 12 words;
  the stretch may have at most 4 words per repeated word (longer = a recap or a list). Overlapping stretches merge.
  Re-detecting keeps `agent` cuts and skips the `dismissed` pairs (`cuts remove` of an auto cut). Retakes told with
  other words are for an agent: `catavan-agent cuts add MEDIA FIRST LAST --reason ...`. In the app they are category
  94 (`PauseRetake`, red, drawn over the pauses, `z: 1` in `Clip.qml`), option `pauseMarkRetakes` (panel checkbox
  Retakes); the comment shows the reason only for agent cuts. A transcript without a cuts file counts as outdated, so
  the pre-edit runs `--pauses-only` once and writes it.
- AI setup (`src/pythoninterfaces/catavanaisetup.*`, Sequence > Pauses > AI Setup…): shows the AI data folder and
  the engine state from `transcribe.py --check` (one `check {json}` line: Python, whisperx, torch, faster-whisper,
  ctranslate2 versions, CUDA and GPU name/memory, Whisper models in the Hugging Face cache; exit 1 when whisperx or
  torch is missing). Install/Repair runs `setup_env.sh DATA_DIR` (bash): `uv` from `<data>/bin`, PATH, or downloaded
  from the GitHub latest release (curl/wget, Linux/macOS, x86_64/aarch64); `uv venv --python 3.12` with
  `UV_PYTHON_INSTALL_DIR=<data>/python`, `UV_PYTHON_PREFERENCE=only-managed`, `UV_NO_CONFIG=1`, cache
  `$UV_CACHE_DIR` or `<data>/cache/uv`; `uv pip install -r requirements.txt`; then `--check`. It refuses a fresh
  install with less than 12 GB free; running it again only installs what is missing (7 s from a warm cache). Progress
  as `progress N stage`. **Windows:** `setup_env.ps1` (PowerShell 5, run with `-ExecutionPolicy Bypass -File`) does the same with `uv-<arch>-pc-windows-msvc.zip` and `envs/whisperx/Scripts/python.exe`. PyPI has only the CPU torch for Windows, so a CUDA-capable card gets `--extra-index-url https://download.pytorch.org/whl/cu128 --index-strategy unsafe-best-match` (the PyTorch index lacks the Windows torchcodec; resolved with `uv pip compile --python-platform x86_64-pc-windows-msvc`: torch 2.8.0+cu128, ctranslate2 4.9.2, as on Linux). CTranslate2 needs cuBLAS/cuDNN, which the torch CUDA wheel carries in `torch/lib`: `transcribe.py` adds that folder to the DLL search path on Windows. The scripts write UTF-8 on Windows (`reconfigure`; pipes default to the ANSI code page), and the AGENTS.md command uses the engine's python (`sys.executable`; Windows has no python). Not run on Windows by me (written on Linux; the script is ASCII, as PowerShell 5 reads a file without BOM as ANSI). Options (`aiModel`, `aiDevice`, `aiLanguage`, `aiGlossaries`) become
  `transcribe.py` arguments (`CatavanAiSetup::transcribeArguments`, not used by `--pauses-only`). When the engine is
  missing, the pre-edit asks to open the dialog. **Transcribe Again** renames `.words.json`, `.txt`, `.pauses.txt`,
  `.cuts.json` to `*.old` (word IDs change, so the suggested cuts can't be kept), remembers the audio tracks of the old
  transcript and enters the pre-edit, which transcribes.
- Mark navigation in the pre-edit: ◀ Previous / Next ▶ in the purple bar call `TimelineController::goToPauseMark`,
  which takes `CatavanPauses::timelineMarks()` (every mark of categories 90-94 mapped to the timeline, one per
  `binId:source frame` key, sorted), steps from the selected mark (or from the playhead when none or several are
  selected), selects it and seeks one second before its start. `catavan-agent cuts preview MEDIA [--marked]` prints
  the sentences without the suggested cuts (or with them inside `[rN: …]`), for the agent to check the result.
- Zoomed-out review: in the pre-edit `Clip.qml` creates the marks on every clip piece, however narrow (outside it a
  piece narrower than 3 icons shows no marker), and draws them at least 6 px (retakes, category 94) or 2 px wide. The
  second row of the purple bar is an overview of the whole timeline: a `Canvas` fed every 500 ms by
  `TimelineController::pauseOverview()` (`[start, end, retake, selected]` per mark plus the duration; repainted only
  when it changes; `timelineMarks()` reads each media's markers once, not once per piece). A click calls
  `goToPauseMarkAt(frame)` (nearest mark within duration/200 frames, retakes first) and scrolls there;
  ◀ Retake / Retake ▶ call `goToPauseMark(direction, true)`, which steps through category 94 only.
- Marks as zones over every track: the pause markers stay range markers of the bin clips (source frames), but in the
  pre-edit `Clip.qml` no longer draws them (its marker loader skips categories 90-94). `CatavanPauses::timelineMarks()`
  maps every marker of every clip piece to the timeline and merges those that overlap, or touch with the same comment
  (the pieces `setZone` writes share one), into one zone
  (`TimelineMark::keys` lists its markers, "binId:source frame"; red if any is a suggested cut): the pieces of a mark
  over cut clips, the same part marked on two media. `Timeline.qml` draws the zones (`pauseZones`, over the tracks
  viewport, above the clips, from `pauseOverview()` = `[start, end, retake, selected, label, category]`), so a zone
  covers every track: removing it cuts that part from all of them (`extractZones` on every active track). A click
  selects a zone (`selectPauseZone`, all its keys; Ctrl toggles; the press is not accepted, so the timeline below
  also moves the playhead), the × deletes it (`deletePauseZone`), Delete deletes
  the selection, and an edge drag shows the new edges locally and calls `resizePauseZone(start, newStart, newEnd)` on
  release. Edges snap (`pauseZones.snapFrame`: `suggestSnapPoint` = clip edges, guides, playhead; plus the edges of the
  other zones; Shift disables it).
- `CatavanPauses::setZone(oldKeys, start, end)` writes a zone back, as one undo step: it takes in every zone the range
  overlaps, and a zone that only touches it through an edge that moved (all edges of a new zone; an edge left where it
  was never joins the neighbour it touches, e.g. the halves of a split zone), removes their markers and the old ones, and sweeps the range: at each point the clip piece under
  it with the best priority (media of the markers replaced, then audio tracks, then any) carries one range marker up to
  its end (timeline to source frames, the inverse of `timelineMarks()`). The comment keeps the ids of every merged mark
  (`r6+manual · retake · 3.1s`); `recordRejectedCuts` splits them on `+`. A user marker at the same source frame is
  never overwritten (the marker starts one frame later). Tested by `vegaspausezonetest`.
- Marks made by hand persist (document property `catavanManualMarks`: per bin clip, `[source start, source end,
  comment]`): `saveManualMarks()` stores the markers whose comment ids include `manual` before the marks are cleared or
  made again in the pre-edit (step change and calibration = `reapply`, `detectInTimeline`, `transcribeAgain`, leaving
  the mode); `restoreManualMarks()` puts them back after every detection (`processNext`) and calibration, in both
  steps; `forgetManualMarks()` drops them when the marked parts are removed or on Clear Pause Marks. The comment is
  kept so the pieces of one zone merge again and the halves of a split zone stay apart.
- Splitting (S = `splitClipsAtCursor`, Cut Clip, Cut All Clips and the razor, which call `cutClipUnderCursor`): in the
  pre-edit they call `TimelineController::splitPauseZone(position)` = `CatavanPauses::splitZone`, which rewrites the
  zone under the cursor as two zones (`removeZoneMarkers` + `writeZone` twice, one undo step) with different comments
  (" (2)" is added to the label of the second when the lengths are equal), so they touch without merging. Dragging an
  edge of one onto the other (`setZone`) joins them again.
- Marks made by hand (for retakes the transcription missed): the checkable ✚ Mark Part button of the purple bar sets
  `root.pauseMarkTool`, which shows `pauseMarkArea` (Timeline.qml) over the tracks; a left drag (snapped like the
  edges) calls `TimelineController::addManualPauseMark(start, end)` on release (right click cancels the drag or leaves
  the tool): `CatavanPauses::addManualMark` = `setZone` of a red zone `manual · marked by hand`, selected.
- Before the zones, the marks were drawn per clip piece (`pauseMarkSpan`, `pauseSourceFrame`, `setPauseDragging`,
  `root.pauseDragBin`, the floating `pauseUnmark` ×): that code is still there but no longer reached in the pre-edit.
- Two steps (menu Sequence > AI Editing > Smart Pre-edit): `CatavanPauses::m_step` 1 marks only the pauses
  (silence/breath/sound), 2 only the retakes (`<media>.cuts.json`), chosen by the tab bar of the panel. Cutting in
  step 1 goes on with step 2 (`setStep(2)` + `setMode(true)`, marks made on what is left); leaving the pre-edit
  returns to step 1. Before the cut of step 2, `recordRejectedCuts()` moves the cuts whose red mark is gone (matched
  by the `rN` that starts the mark comment) to the `dismissed` list of the cuts file, for media whose red marks were
  put on the timeline in that step; `retakes.update_auto` never suggests them again.
- Scope (`CatavanPauses::Scope`, static, `scope()`/`setScope()`): the pre-edit works on a part of the timeline
  [start, end) and one audio track, the voice. Entering (`setMode(true)`, Detect Pauses, Transcribe Again outside the
  pre-edit) calls `chooseScope()`: the part is the In/Out zone (`zoneIn/zoneOut`, drawn blue), else the span of the selected clips,
  else a message asks for one; a dialog then lists the audio tracks with clips in the part (tag, name, media) and
  preselects the last track used or the one with the most audio there. `scopeBinIds()` gives the media of the voice
  track in the part, and `m_voiceStreams` the audio stream each one plays (`AudioStreamIndexRole`, 1-based like
  `transcribe.py --audio-track`, only for media with several streams): `processNext` transcribes that stream, and
  sets aside (`.old`) a transcript made from another one. Detection sets `kdenlive:catavan_analyze` back to analyzed
  on those media (the subtitles still skip media set to 0 by the old check-box list, removed from the panel, which now
  shows the scope). `timelineMarks` only reads clips that reach the part, clamps the marks to it, and reads clips of
  other tracks only where the voice track has no clip (another camera or the same media placed elsewhere would put
  marks at other moments). `setZone`/`writeZone` clamp to the part and prefer the voice track (a piece of lower
  priority stops where a better one starts). The same marker on the same media used twice gives two marks (merged
  only when they overlap or touch). `markedZones()` is built from `timelineMarks()`, so the cut and the summary follow
  the scope. Cutting in step 1 shrinks the part by the frames removed and keeps it for step 2 (`m_keepScope`, also
  used by Transcribe Again); leaving the pre-edit clears it. `extractZones` still cuts every active track, so the
  other cameras and video-only clips follow the cuts.
- A transcript is used only while its `source.size` matches the media (`transcriptPath()`, cached per file state):
  another file saved later under the same name is transcribed again instead of getting the old words. Before that,
  `processNext()` moves the old transcript files (`.cuts.json` included) to `.old`, so the new transcript does not
  inherit the agent's cuts and dismissed ranges of the old file (other word IDs).
- Automatic subtitles (AI Editing > Automatic Subtitles; `src/pythoninterfaces/catavansubtitles.*`): the words of
  `<media>.words.json` (source time) are placed on the timeline through the pieces of each media, as the pause marks
  are (a word shows in the piece holding its middle; a media is placed by the track holding most of it; unchecked
  media are skipped), and grouped by `CatavanSubtitles::groupWords` (split after a pause over 0.7 s, a sentence end,
  the most characters (42; 18 in shorts), 6 s (3 s in shorts) or another media; 0.3 s of hold, never over the next
  one). They
  go to the subtitle track, layer 0, named `catavan:<bin>:<first>-<last>` (word ids), outside the undo history.
  After each change of the timeline model (debounced 600 ms; skipped while the layout signature is unchanged) only
  the `catavan:` subtitles are replaced, so subtitles made by hand stay. Kdenlive itself also cuts and moves
  subtitles (a zone removed on all tracks, its undo): the next update puts them back in place. A corrected text is
  kept per word in the project (bin clip property `kdenlive:catavan_corrections`, JSON word id -> text, "" hides the
  word; same word count: word by word, else all on the first word). Only a subtitle still exactly where the last update put it counts as
  corrected (the reference is the last update, or what an update would make right after opening). The choice is
  kept in the project (document property `catavanAutoSubtitles`); `MainWindow::connectTimeline` calls
  `timelineChanged()` to follow a project opened or a sequence switched.
- Subtitle options (AI Editing > Subtitle Options…, `CatavanSubtitles::showOptions`), document properties of the
  project: `catavanSubtitleFormat` (`shorts` or empty), `catavanSubtitleMaxChars` (empty: by the format),
  `catavanSubtitleHighlight` (`1`). Shorts use the style `Catavan Shorts`, made once in the project (font
  min(width, height)/10, bold, thick outline, MarginV height/5): edits in the style editor stay. The highlight of
  the spoken word is in the event text as ASS override tags (`CatavanSubtitles::highlightedText`): each word
  `{\1c<base>\t(on,on+1,\1c<yellow>)\t(off,off+1,\1c<base>)}` (ms from the subtitle start; off = start of the next
  word), base = the primary colour of the style; each word resets to base because tags carry to the next words.
  libass renders it in the monitor and the render; SubTitle.qml shows the text without `{...}`, and the harvest of
  corrections compares texts without tags. The export to SRT (`SubtitleModel::saveSubtitleData`) drops the `{\...}` blocks.
- Edit suggestions of an AI agent (`src/pythoninterfaces/catavansuggestions.*`, AI Editing > Place Agent
  Suggestions): `catavan-agent suggest add PROJECT TYPE FIRST LAST --text … [--needs …] [--asset …]` writes
  `transcripts/<project>.suggestions.json` next to the project (`{"version":1,"suggestions":[{id, type, media, first, last, text, needs?, asset?}]}`,
  word IDs of the media transcript; written aside and renamed). `MainWindow::connectTimeline` calls
  `CatavanSuggestions::timelineChanged()`, which moves a suggestions file of an older version (next to the project) into
  `transcripts/` and watches the file, the `transcripts` folder and the project folder, where the agent makes that
  folder with its first suggestion (QFileSystemWatcher; again after
  Save As, through `KdenliveDoc::docModified`), and the timeline model (dataChanged/rows*/modelReset, 150 ms
  debounce). `refresh()` computes for each suggestion the frames from the start of its first word to the end of its
  last one where they fall on the timeline now (the pieces of the media on the track holding most of it, as the
  subtitles) and draws it on a track of its group: images/videos/animations/layout and on-screen text on video
  tracks, music/emotion and sound effects on audio tracks. A group's tracks carry the track property
  `kdenlive:catavan_ai` = visual|text|music|sfx; overlapping zones of a group go on separate lanes (greedy by
  start), one track per lane, overflow on the last. Tracks are made only for suggestions not yet in the document
  property `catavanPlacedSuggestions` (File mode, 1.5 s after the file changes, 5 s after opening: an audio track
  rebuilds the mixer, which crashed during window setup) or for all (menu): first an empty track of the right kind
  (no clips, no compositions, renamed), else a new one (`requestTrackInsertion`, video on top, audio at the
  bottom); one undo step. The zones are not in the project: `TimelineController::aiZones` (maps id, track, start,
  end, color, label, text, tip), empty while hidden (`aiSuggestionsVisible`, toolbar action
  `catavan_show_suggestions`, "AI" with an eye). `Track.qml` draws them over the clips like the pause marks; hover
  shows the tip in the status bar; × calls `dismissAiSuggestion`, which moves the suggestion to the `dismissed`
  list of the file (undo writes the file back). A click selects a zone (`selectAiSuggestion`, white border; not over
  a clip: `hasClipAt` lets the click through) and `deleteSelectedClips` dismisses the selected one; any other
  selection unselects it. While a clip is dragged or trimmed (`draginprogress` or a mouse button down) the refresh
  waits. Save As copies the suggestions file to the new name. Cuts the agent suggested (`<media>.cuts.json`, read
  through `cutsOf()`, which reads a file again only when its modification time changed; source `agent`, not touching a `dismissed` range) show as red zones (kind `cut`) over the track holding the media
  until one is clicked (`reviewAiCuts` → `CatavanPauses::reviewRetakes`, step 2 of the smart pre-edit) or the
  pre-edit is open; they are then kept in the document property `catavanSeenCuts` (`file|id|from-to`). Projects from before kept suggestions as range guides (category
  80 + type index, comment = text · missing: needs · file: asset): those are removed once, not undoable
  (document property `catavanSuggestionsOnTracks`). The categories stay for zones the user marks by hand;
  `catavan-agent zones PROJECT` lists the range guides of the saved project
  with the words said in them; `show` skips media with `kdenlive:catavan_analyze` = 0.
- Guide for AI agents: `data/scripts/catavan-ai/AGENTS.md` (`{{AGENT}}` replaced by the command line of
  `catavan_agent.py`). `catavan-agent guide` prints it, `catavan-agent init FOLDER [--force]` writes `AGENTS.md` and a
  `CLAUDE.md` that imports it (`@AGENTS.md`: Claude Code reads only CLAUDE.md; every other agent reads AGENTS.md),
  keeping files of the user that differ. The guide opens with the "start" pass ("inicie"): read the timeline,
  mark retakes, suggest edits avoiding the suggested cuts, then report and ask what's next. Sequence > Pauses > Prepare
  Folder for AI Agents runs `init` on the folder of the saved project (system `python3`, else the engine's Python).
- Pause pre-edit in the app (patch `ai-pauses`, option `pauseTools`; `src/pythoninterfaces/catavanpauses.*`):
  Sequence > Pauses and the timeline clip menu > Pauses. **Detect Pauses** works on the scope (see Scope below): for
  each bin clip with audio on the voice track in the part it reads `<media>.words.json`, or runs
  `transcribe.py` first (QProcess on `<aiDataDir>/envs/whisperx/bin/python`; exit code 2 = several audio tracks with
  sound → `chooseAudioTrack()`: `--list-tracks` in `m_process`, asynchronous so the interface does not freeze while
  it measures the tracks, then a QInputDialog). Each pause that passes the filters (`pauseMinDuration`,
  `pauseMarkSilence/Breath/Sound`; defaults 0.3 s; `pauseMarginAfter` 0.08 s kept after the speech that ends at the
  pause, `pauseMarginBefore` 0 s kept before the next speech; edges rounded to the nearest frame) becomes a range marker on the bin clip (source time) in category 90 silence, 91
  breath, 92 sound, or 93 review when longer than `pauseMaxDuration`; `pauseMargin` (at most a third of the pause) is
  kept on each side, except before the first word / after the last. Detecting again replaces the pause markers of
  the clip; one undo step. The categories are added to the project's guide categories (`ensureCategories`).
  When a project is opened its clip markers are read before its guide categories, and
  `MarkerListModel::importFromJson` turns an unknown category into `type % 9`: pause markers came back as ordinary
  markers of categories 0-3, and saving again lost them. The pause categories are registered in `pCore->markerTypes`
  first (`CatavanPauses::registerCategories`).
  `MarkerListModel` gets `friend class CatavanPauses` for the undoable `addRangeMarker`.
- In `Clip.qml` markers of categories 90-93 cover the clip height (35 % opacity), keep the range resize handles, and
  show a × on hover that deletes the marker ("keep this part"); clicks on their body go to the clip. They are shown
  whenever their range meets the clip (source frames, speed applied), not only when they start inside it.
  `TimelineController::deleteMarker` skips its bounds check when a marker exists at the position (a pause starting
  before the clip in point).
- The pause marks only exist during the pre-edit: entering it always runs a detection (the mode starts when it has
  marked something), leaving it removes the pause markers of every timeline clip ("Clear pause marks" undo step), and
  Remove Marked Pauses removes them in the same undo step as the cut (`extractZones` takes the undo/redo of changes
  already done). `Clip.qml` does not load pause markers outside the mode, so markers saved in older projects stay
  hidden until the next pre-edit replaces them. Remove Marked Pauses outside the mode starts the mode instead.
- Pause pre-edit mode (`catavan_pause_mode`, not checkable: it enters the mode, or leaves it when triggered by Exit; the
  pre-edit actions are in their own "AI Editing" action category, because those of "Current Selection" are disabled
  while no clip is selected, as always in the pre-edit; entered after a detection that marked something): `TimelineController::setPauseMode`
  sets `TimelineModel::setEditFrozen`, which makes `TrackModel::isLocked()` true for every track without touching
  `kdenlive:locked_track`, so nothing about it is saved and every timeline operation (move, trim, razor, delete,
  insert) is refused as on locked tracks; `setTrackLockedState` is ignored meanwhile. Markers have no lock check, so
  the marks stay editable. QML: the drag proxy and the clip menu are disabled, clips keep their normal color, a click on
  a pause marker selects it (`pauseSelection`, `"binId:frame"`; Shift/Ctrl toggles) and moves the playhead to it, and a
  bar at the bottom of the timeline offers Remove Marked Pauses and Exit. `deleteSelectedClips` (Delete) removes the
  selected pause markers instead (`CatavanPauses::removeMarks`, one undo step). Mute/hide (`hideTrack`) works without
  undo entries during the mode and the hide states saved when it started come back when it ends.
- Calibration panel (`CatavanPauses::buildPanel`, a `Qt::Tool` QDialog shown while the mode is on, closing it leaves
  the mode): margin after the speech and before the next speech (slider + spin box, 0-0.5 s), silence below the voice
  (`pauseSilenceDb`, 10-40 dB), shortest pause, review limit and the kinds to mark. A change is saved in the settings
  and, 350 ms later: if a transcript's pauses were found with another `silence_db` (`pausesOutdated`), the clips go
  through `processNext()`, which runs `transcribe.py --pauses-only --silence-db` (about a second each) and marks them
  again; otherwise the pause markers of every timeline bin clip with a transcript are replaced (`applyMarkers(binId, undo, redo)`, one "Calibrate pauses" undo step), so marks edited by hand are redone.
  A summary (marks, seconds to remove, from `markedZones`, the same zones the cut uses) refreshes every 700 ms;
  Remove Marked Pauses and Exit Pre-edit buttons.
- Range marker resize preview (`Clip.qml`): the edge handles no longer change the dragged delegate only; they set
  `TimelineController::markerPreview` (`[binId, frame, newFrame, newDuration]`), and every marker delegate of the same
  bin clip at that frame draws `shownPosition/shownDuration` from it, so the video and audio clips follow the drag
  live. The model is changed once on release (`resizeMarker`, whose clip-bounds check is skipped when the marker
  exists, as for `deleteMarker`). The preview values are copied before `clearMarkerPreview`: a QVariantList property
  read in QML is a live reference in Qt 6, not a copy, so reading it after clearing gives an empty list.
- **Remove Marked Pauses** leaves the pre-edit mode first (the cut needs the user's own locks), then takes the zones
  of `timelineMarks()` (inside the scope), which maps the markers to
  timeline frames as `Clip.qml` draws them (`pos + round(src / speed) - in`, clamped to the clip), merges the zones and
  calls `TimelineController::extractZones` (new): `extractZoneWithUndo` from the first zone to the last (each one moved
  back by the frames already removed, so a cut only ripples the rest of the clip), on every
  track that receives timeline operations (locked tracks, e.g. music, are left alone), guides removed/moved as in
  `extractZone`, one undo step. The zones are cut in steps of about 150 ms with `QTimer::singleShot(0)` in between, so
  the timeline redraws; a window-modal `QProgressDialog` shows part N of M, its timecode and the seconds removed, and
  the playhead follows. Each zone gets its own undo/redo pair, joined into one undo step at the end: chaining them
  (`UPDATE_UNDO_REDO`) copies the whole chain at every clip move. With both changes 130 cuts take 0.6 s in the model
  instead of 17 s (and the order last-to-first alone made every cut ripple all the earlier pieces). Stop keeps what
  was cut (one undo step); `extractZones` returns at once and calls
  `finished(done, stopped)`. Cutting everything in one call froze the window for minutes. Test:
  `tests/vegaspausecuttest.cpp` (it disconnects the model from the controller: without a main window, the selection
  change asks `pCore->activeTool()` of a null window). Groups whose members are all on those tracks stay grouped. Review markers (pauses
  longer than `pauseMaxDuration`) are cut too: their color only asks for a look first. The markers stay on the bin clip; the cut parts are simply no longer on the timeline.
- AI data folder: setting `aiDataDir` (empty = `<AppLocalData>/ai`). `tools/run-dev.sh` links `data/scripts` into the
  dev data folder so `QStandardPaths` finds `scripts/catavan-ai/transcribe.py`. `transcribe.py` sets
  `sys.dont_write_bytecode` (no `__pycache__` in the source tree).
- `catavan_agent.py show PROJECT` maps every clip of the audio tracks back to source time (timewarp: entry frames ×
  `warp_speed`) and prints the words whose midpoint falls inside each clip, in timeline order.

## Structure

```
setup.sh            distribution dependencies + sources + .stignore (idempotent)
build.sh            builds MLT, the WSOLA CLI and Catavan; starts Catavan (./build.sh --help)
versions.env        versions/URLs/sha256 of the tarballs
src/                modified sources (kdenlive-26.08.2, mlt-7.42.0) — not in Git, created by setup.sh
upstream/           untouched copies, base of the diffs — never edit; not in Git
patches/            catavan.patch (everything, applied by setup.sh), <feature>.files (file list) and <feature>.diff
packaging/
├── flatpak/        com.hexoby.Catavan.json + build.sh (bundle in ~/.cache/catavan-build/packages)
├── appimage/       build.sh + collect.sh + AppRun (AppImage made from the Flatpak build)
└── windows/        build.sh + catavan.nsi (portable .zip and NSIS installer made from the MSYS2 build)
tools/
├── make-patch.sh   writes patches/<feature>.diff and catavan.patch; without argument, finds orphan files
├── rebrand/        "Kdenlive" → "Catavan" in the interface strings (code and translations)
├── monitor-speed-test/  playback speed test tools (see above)
└── wsola-cli/      CLI + compare.html (A/B against Chrome)
```

Outside the source tree: `~/.cache/catavan-build/{downloads,build,install,env.sh}`.

Build options of `build.sh`:

- `EXTRA_MODULES` (default 1): the optional MLT modules Glaxnimate, OpenCV (tracking) and RNNoise. On Debian/Ubuntu,
  without an rnnoise package, `build_rnnoise` builds the release tarball (`versions.env`, downloaded by `setup.sh`)
  as a static PIC library in the prefix, linked into the module. `EXTRA_MODULES=0` for faster development builds.
- `NO_INSTALL=1`: builds without `cmake --install` (installing replaces the libraries of a running Catavan).
- `cmake_build` reconfigures when the flags change (`.build-flags` in the build directory).
- The cache path is resolved with `realpath`: with `~/.cache/catavan-build` as a symbolic link to another disk, the
  relative include paths that AUTOMOC writes from the link path did not resolve (Glaxnimate).
`source ~/.cache/catavan-build/env.sh` puts the local `melt`, `wsola-cli` and `catavan` in the PATH.

## Packages

- **Flatpak** (`packaging/flatpak/build.sh`): the manifest is the Flathub manifest of Kdenlive 26.08.2 with
  `com.hexoby.Catavan`, MLT and Catavan from `src/` (`dir` sources: run `setup.sh` first) and the optional MLT modules
  (RNNoise added as a module). It writes a single-file bundle (`flatpak build-bundle`, runtime from Flathub). State
  and cache in `~/.cache/catavan-build/flatpak`; the first build takes about an hour, later ones only rebuild what
  changed.
- **NVIDIA headers:** the KDE SDK 6.11 has nv-codec-headers 13.1, whose NVENC needs driver 610 or newer ("Driver does
  not support the required nvenc API version. Required: 13.1"). The manifest builds nv-codec-headers 12.2 (driver 550
  or newer) before FFmpeg, and FFmpeg gets `--extra-cflags=-I/app/include`: without it, the SDK headers in
  `/usr/include` won.
- **AppImage** (`packaging/appimage/build.sh`, after the Flatpak): `flatpak build` runs `collect.sh` inside the
  Flatpak build sandbox (`/app` = the build, `/usr` = the KDE SDK). It copies `/app` (locale links resolved, no
  `lib/debug`), the Qt plugins, QML modules and Qt/KF6 translations of the SDK, writes `qt.conf`, and linuxdeploy
  copies the libraries they need. `AppRun` sets the MLT, frei0r, LADSPA and Qt paths and `PACKAGE_TYPE=appimage`.
  Needs glibc 2.42 (the runtime's) or newer.
- **D-Bus name:** `KDBusService` registers `com.hexoby.catavan.*` (from the organization domain), which differs from
  the app ID `com.hexoby.Catavan` in case. Flatpak only lets an app own names under its app ID, so the manifest has
  `--own-name=com.hexoby.catavan.*`; without it Catavan exited at start ("Failed to register name").
- **Translations in the bundle:** `"separate-locales": false`. flatpak-builder moves `share/locale` into a
  `com.hexoby.Catavan.Locale` extension by default, and `flatpak build-bundle` writes only the app: the installed
  bundle had no Catavan translation at all (only the runtime's, e.g. File/New in pt-BR next to Edit/View in English).
- **Union style (AppImage):** outside Plasma, `KStyleManager` picks the KF6 default widget style, Union, which reads its
  stylesheets from `share/union`. `collect.sh` copies them from the SDK; without them Catavan crashed at start on
  GNOME and other desktops (it worked on Plasma, whose platform theme picks Breeze).
- In both packages, Kdenlive's sandbox detection sets the settings file to `catavan-appimagerc` / `catavan-flatpakrc`
  (upstream: `kdenlive-<package>rc`, shared with the Kdenlive AppImage).
- Interface tests in the Qt `vnc` platform have no OpenGL: playback does not advance, and closing after pressing play
  crashed or hung in the MLT consumer (also with the development build). On the real screen (play and close through
  D-Bus: `org.kde.KMainWindow.activateAction monitor_play`, then `QWidget.close`) both packages closed in about 1 s.
  Judge closing only on a real screen.
- Tested headless: `catavan --version`, a `melt` render with timewarp 1.1 + WSOLA to `h264_nvenc` (duration 4.544 s
  from 5 s), NVDEC decoding, the optional modules in `melt -query`, and an offscreen start of the AppImage with no
  missing QML module or plugin.
- **Windows .zip** (`packaging/windows/build.sh`, MSYS2 UCRT64 shell, after `./build.sh`): copies the install prefix
  (`bin/`, `lib/mlt`, `lib/frei0r-1`, `share/mlt`; executables and MLT modules with `strip --strip-debug`, the
  RelWithDebInfo `catavan.exe` is ~700 MB otherwise), FFmpeg, MediaInfo and `kioworker.exe`, the Qt plugins and QML
  modules of MSYS2 into `lib/plugins` and `lib/qml` (found through `bin/qt.conf`), the KDE data of MSYS2 into
  `bin/data` and `etc/fonts` for fontconfig. Then it walks the imports of every `.exe`/`.dll` (`objdump -p`) and
  copies each DLL found in `$MINGW_PREFIX/bin` until nothing new appears. DLLs loaded at run time are invisible to
  the walk: `libmediainfo-0.dll` is copied by name. `Catavan.cmd` at the top starts `bin\catavan.exe`. Output:
  `packages/Catavan-<version>-windows-x86_64.zip` + `.sha256` (bsdtar).
  - It refuses a build of another version: the first `<release version>` of the installed metainfo must match the
    version of the sources. Without `CATAVAN_BUILD_CACHE` in the shell, the default cache can hold an old build that
    would otherwise be packaged under the new name (it happened with 0.4.0).
  - Icon colors (`main.cpp`, patch `branding`): `KIconTheme::initTheme()` runs before the `QApplication` and adds
    `<plugin path>/kiconthemes6` (the KIconEngine, which recolors Breeze icons for the color scheme) only for the
    plugin paths Qt knows at that moment. `bin/qt.conf` is read only once the application exists, so in the package
    Qt's plain SVG engine drew the icons dark on the dark scheme (the development build worked through
    `QT_PLUGIN_PATH` of `catavan.cmd`). On Windows, `main.cpp` adds `<exe dir>/../lib/plugins` (from
    `GetModuleFileNameW`) before `initTheme()`. Checked on screen: `KIconEnginePlugin.dll` loads from the package.
  - Executable icon: `ecm_add_app_icon` needs `icotool` (MSYS2 `icoutils`, in `setup.sh`); without it CMake only
    warns and `catavan.exe` has no icon, so the shortcuts and Installed apps show a blank one.
  - Qt's test QML modules are left out: their build leftovers had 166-character relative paths, and `Expand-Archive`
    failed under the 260-character limit. The longest path is now ~143 characters, fine inside `Downloads`.
  - Tested with `PATH=C:\Windows\system32;C:\Windows`: `melt -query` (opencv.tracker, rnnoise, glaxnimate, wsola,
    frei0r), a timewarp 1.1 + WSOLA render to `h264_nvenc` (4.565 s from 5 s), NVDEC through `-hwaccel cuda`, and
    an offscreen start: all 300 loaded modules come from the package or `C:\Windows`, and every QML import of
    Catavan exists in `lib/qml`. Offscreen it stops at the welcome screen, so the timeline needs a test on screen.
- **Windows installer** (`catavan.nsi`, NSIS 3 from MSYS2, built by the same script from the same folder):
  `…-setup.exe`, LZMA solid (157 MB against 245 MB of the zip, ~720 MB installed). Program Files for all users
  (admin), Start menu and desktop shortcuts, Installed apps entry (`HKLM\…\Uninstall\Catavan`, with
  `QuietUninstallString`), English or Brazilian Portuguese chosen from the Windows language.
  - `.kdenlive`: only `OpenWithProgids` → `Catavan.Project`; the default app (an installed Kdenlive) is kept.
  - Install and uninstall remove `bin`, `lib`, `share`, `etc`, `translations` by name (no stale DLLs after an update,
    nothing else in the folder touched). For that to be safe the directory page always appends `\Catavan` to the
    chosen folder (`EnsureOwnFolder`); a silent install with `/D=` skips that page, so the folder given must be one of
    its own.
  - An open Catavan blocks the install (retry/cancel), checked by opening `catavan.exe` for writing.
  - Uninstalling keeps `%LOCALAPPDATA%\catavanrc` and the user data.
  - Tested: `/S /D=<folder>` install (files, registry, shortcuts, "Open with", modules from the installed folder) and
    `uninstall.exe /S` (everything removed, settings kept). The interactive pages were not tried by me.
  - Not signed: SmartScreen shows "unknown publisher" until it is signed (README tells how to proceed).

## Decisions

- **Versions:** Kdenlive 26.08.2 (KDE Gear, sha256 checked against KDE's) and MLT 7.42.0. Kdenlive needs
  Qt ≥ 6.10, KF ≥ 6.21, KDDockWidgets ≥ 2.4 — Ubuntu 26.04 has them in apt.
- **Distributions:** Debian/Ubuntu with an explicit package list (tested on Ubuntu 26.04); Fedora/openSUSE through
  builddep of `mlt`+`kdenlive`; Arch through the dependencies of the `kdenlive` package. Only Ubuntu was tried.
- **Windows:** MSYS2, UCRT64 environment (MinGW GCC), detected through `MSYSTEM`. MSYS2 packages Kdenlive and MLT with
  the same versions, so every dependency comes from pacman (`MSYS2_PKGS` in `setup.sh`). KDE Craft (MSVC) was not used:
  it builds Qt and KF6 from source. Differences in `build.sh` when `MSYSTEM` is set:
  - MLT with `WINDOWS_DEPLOY=OFF` (bin/ + `lib/mlt` + `share/mlt`; MLT finds them relative to the executable, the
    `MLT_*` variables of `env.sh` are not used) and `MOD_MOVIT=OFF` (no movit package).
  - Kdenlive with `BUILD_RUN_QMLLINT=OFF`: the qmllint of Qt 6.12 rejects upstream QML (`confusing-expression-statement`
    in `ClipThumbs.qml`).
  - KDE data installs to `bin/data` (ECM on Windows), where Qt looks next to the executable. `env.sh` only sets `PATH`,
    `QT_PLUGIN_PATH` and `QML_IMPORT_PATH` (Windows paths separated by `;`); `catavan.cmd` does the same for a double
    click.
  - frei0r: on Windows MLT only looks for the plugins in `lib/frei0r-1` next to the executable (no `FREI0R_PATH`), so
    `build.sh mlt` copies the MSYS2 plugins there (7.7 MB; a junction would be followed by `--clean`).
  - Starting Catavan from a hidden console (`Start-Process -WindowStyle Hidden`) hides its first window too.
  - No notifications (patch `windows-notifications`): the KNotifications of MSYS2 is built without D-Bus and without
    SnoreToast, so it creates no plugin and `KNotificationManager::notify()` dereferences a null plugin. Every event
    with an action in the notifyrc crashed (render started/finished, "Saving successful"). The 7 sends and the
    *Configure Notifications* menu entry are under `#ifndef Q_OS_WIN`.
  - The AI engine needs an NTFS or ReFS disk: `uv` links the Python version folders with junctions, which exFAT, FAT32
    and cloud drives refuse (os error 1). `setup_env.ps1` checks `DriveFormat` first and fails with a clear message.
- **MLT modules off:** xine, ndi (proprietary SDK) and, on Windows, movit (no MSYS2 package). Glaxnimate, OpenCV and
  RNNoise are on with `EXTRA_MODULES=1` (the default; see "Structure").

## Testing

- In a locale with a decimal comma (pt-BR), `melt timewarp:1.1:file` reads the speed as 1. Use `LC_ALL=C` with melt
  on the command line.
- Kdenlive tests (with the Catavan ones) build separately in `~/.cache/catavan-build/build/kdenlive-tests`
  (BUILD_TESTING=ON); run them with `QT_QPA_PLATFORM=offscreen ./bin/vegasrippletest` (and `vegascrossfadetest`,
  `vegasgrouptest`, `vegasselectiontest`). On Windows MLT looks for its modules next to the executable (`../lib/mlt`): copy the test
  executable to `install/bin` and run it there, otherwise it crashes at start.
- Whole suite: `QT_QPA_PLATFORM=offscreen ctest` in the tests build. Run it with an empty `XDG_CONFIG_HOME`: the tests
  read `~/.config/kdenliverc` of an installed Kdenlive (`mix_duration=30` made `mixtest` and `replacetest` fail at
  their first check). With the Catavan defaults, 2 upstream tests fail on purpose (checked on 2026-10-26, 36 of 38
  pass): `modeltest` (see `group-tracks`) and `mixtest`, where resizing a grouped clip next to a mix is refused
  upstream and pushes the group with `groupTrimPush` (it passes with the option off). The SIGSEGV that follows in
  `mixtest` comes from the test itself: a failed section leaves its document open and the next run destroys the
  timeline after the document.
- Locale: `MainWindow` puts the MLT numeric locale back to C (`LocaleHandling::resetLocale`); the tests never create it,
  so with a decimal comma locale (pt_BR) MLT saved times as `00:00:02,160` and read them back as 2 s (the "Cut inside a
  crossfade, saved and opened again" case got a 51 frames clip). `tests/TestMain.cpp` now calls `resetLocale` after
  creating the `QApplication`. Saved projects of the app were never affected (`LC_NUMERIC="C"`, dot decimals).
- Running the development build: `tools/run-dev.sh [build dir]`. The build is never installed, so its data files
  (`kdenlivetranscodingrc`, `encodingprofiles.rc`, `profiles.xml`...) are missing from `<datadir>/catavan`: the
  transcoding dialog had no profile and the task stopped with "INVALID TRANSCODING PROFILE". The script links them from
  `data/` into `<build>/devdata/catavan` and puts that folder first in `XDG_DATA_DIRS`.
  Effects, transitions, generators, titles and lumas are flattened from several source folders at install time; the
  script runs just their `cmake_install.cmake` into `<build>/devprefix` (also in `XDG_DATA_DIRS`). Without them, a
  clip's fade handle crashed (`fade_to_black` unknown, `std::out_of_range`); `EffectStackModel::doAppendEffect` now
  refuses an effect missing from the repository with a message.
- Interface without a screen: Qt has a `vnc` platform plugin (`catavan -platform vnc:size=1920x1080:port=5977`); a
  minimal RFB client in Python (RFB 3.3, no password) can click, type and capture the screen. Close the instance at
  the end: a forgotten instance keeps the port and later captures show it.

### WSOLA CLI

```bash
./build.sh cli
~/.cache/catavan-build/install/bin/wsola-cli voice.wav            # writes voice.1.1x.wav and voice.2x.wav
~/.cache/catavan-build/install/bin/wsola-cli voice.wav 0.5 1.5     # other speeds
```

To compare, open `tools/wsola-cli/compare.html` in Chrome and choose the original and the output. Checked with
synthetic signals: exact durations (N/rate), 440 Hz pitch kept at 1.1x and 2x, no gaps or clipping.
