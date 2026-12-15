# AutisticIndexControllerIntegrationKit (AICI)

## Index controllers with a Steam Frame (PC streaming)

The Steam Frame tracks itself with cameras and has no Lighthouse support. Index
controllers are tracked by base stations. This kit makes SteamVR on the PC run
both tracking systems at once, and Space Calibrator lines them up so the Index
controllers appear in the right place relative to the Frame.

This only works when the Frame is streaming from a Windows PC running SteamVR,
not when games run on the Frame itself.

### What you need

- Windows PC with Steam and SteamVR
- Steam Frame, connected to the PC for streaming
- Base stations (1.0 or 2.0, set up as normal and plugged into power)
- Index controllers
- **Two Watchman USB dongles**, one per controller. Without an Index headset
  there's nothing else for the controllers to connect to. Put them on a USB
  extension cable where they can see the controllers, not behind the PC.
  For testing, an Index headset can stand in for the dongles: see
  [Testing with an Index headset as the receiver](#testing-with-an-index-headset-as-the-receiver).
- Recommended: a Vive Tracker (or a third dongle-paired device) fixed firmly to
  the Frame, for continuous calibration (see step 4)

### Steps

1. **Close SteamVR completely.**
2. Double-click **`Setup.bat`**. It backs up `Steam\config\steamvr.vrsettings`,
   enables multiple drivers and the Lighthouse driver, turns off the Frame's
   hand tracking in SteamVR (see below), and checks for receivers. Anything
   marked `[WARN]` or `[FAIL]` needs fixing first.
3. Start SteamVR with the Frame connected. The Frame should still be the
   headset. Pair each Index controller to a dongle (only needed once): see
   [Pairing the Index controllers to the dongles](#pairing-the-index-controllers-to-the-dongles).
4. Install **Space Calibrator** (free on Steam), then **restart SteamVR** so
   its driver loads, and open it from the SteamVR dashboard. If it says
   *"Space Calibrator driver unavailable"*, see
   [Space Calibrator driver unavailable](#space-calibrator-driver-unavailable).
   Keep a **Frame controller switched on** for this step: it's what the Index
   controller is matched against.
   - Reference space: a **Frame controller** (the device tracked by the Frame)
   - Target space: an **Index controller**
   - Strap or tape the two together, or grip them together so they can't
     shift against each other. Any slip during calibration ruins it.
   - Hold them **in front of your face**, where the Frame's cameras can see
     the Frame controller, and in view of the base stations.
   - Click **Start Calibration** and, for the whole calibration, slowly
     rotate them through every direction: tilt forward and back, roll left and
     right, turn left and right, while also moving them around. Rotation
     matters more than distance; just waving them in one plane fails.
   - If it fails, see [Calibration fails](#calibration-fails).
   - If a tracker is fixed to the Frame, use **Continuous Calibration** with
     the headset as reference and the tracker as target. This fixes the drift
     that happens when the Frame recentres itself.
   - **Make it start with SteamVR.** Its calibration is only applied while
     it's running; without it the Index hands appear far away from your real
     hands. The Steam version of Space Calibrator isn't listed under SteamVR's
     *Choose Startup Overlay Apps*, so `Setup.bat` sets SteamVR's autolaunch
     flag for it directly (tested: it starts a couple of seconds after the
     Frame connects). If it ever doesn't start, open it yourself (from the
     Steam library or the SteamVR dashboard) before playing.
5. Once calibrated, switch the Frame's own controllers off. Then switch the
   Index controllers off and on again, so they connect after the Frame and take
   the left- and right-hand roles. Calibration is saved and stays applied.
6. With SteamVR still running, double-click **`Check.bat`**. It writes
   `IndexOnFrame-report-<date>.txt` in this folder. Send that file back.

To undo the settings change, close SteamVR and double-click **`Revert.bat`**.
The timestamped `.bak-` copies next to `steamvr.vrsettings` are full backups.

### Pairing the Index controllers to the dongles

Each dongle holds one controller, so you pair twice, one controller at a
time. Pairing is saved on the dongle and controller, so it only needs doing
once (or again if you move the controllers to other receivers).

1. Plug both dongles in (on the extension cable or hub) and **unplug the
   Index headset** if one is connected, so the controllers can't pair to it
   instead.
2. Start SteamVR with the Frame connected.
3. Switch both Index controllers **off**: hold the system button (the small
   button below the trackpad) until the light goes out.
4. In the SteamVR window, open the menu (☰) and choose **Devices > Pair
   Controller**, then pick the **Index controller** type if it asks.
5. On the **first** controller, hold the **system button and the B button**
   together until the light blinks **blue**. Keep it close to the dongles.
6. Wait until SteamVR says it's paired and the light turns solid. The
   controller's icon appears in the SteamVR window.
7. Repeat steps 4 to 6 with the **second** controller. SteamVR uses the
   other, free dongle.
8. Check both controller icons show in the SteamVR window, and run
   `Check.bat`: the report should show 2 Watchman dongles.

The system button doesn't do anything in games on a Frame (see
[What works where](#what-works-where)), but it still switches the controllers
on and off and starts pairing, because that happens on the controller itself.

**If pairing doesn't work:**

| Problem | What to do |
|---|---|
| Light never blinks blue | Switch the controller fully off first (step 3), then hold both buttons again. Charge it if the light doesn't come on at all. |
| SteamVR times out | Hold the controller close to the dongles and try again. Unplug and replug the dongle, or try a different USB port. |
| Second controller won't pair | SteamVR found no free receiver. Check the report shows 2 dongles. If one is missing, plug it straight into the PC to rule out the hub or cable. |
| Controllers connect to the Index headset instead | They're still paired to it. Unplug the headset and pair them again. |

**Switching back to the Index headset as the receiver:** plug the headset in
(power and USB), unplug the dongles, and pair both controllers again the same
way. A controller is only paired to one receiver at a time.

### What works where

**Tested on a Steam Frame** (Index headset used as the receiver):

| | Result |
|---|---|
| Hands line up with real hands (Space Calibrator running) | Works, and stays lined up |
| Space Calibrator starting with SteamVR (set by `Setup.bat`) | Works |
| Triggers, A/B, thumbstick, trackpad, grip | Work in PC VR games |
| Finger tracking | Works |
| Haptics (vibration) | Works |
| System button (small button below the trackpad) | **Does nothing** |
| Index controllers in the Frame's own menus | **Not shown, no input** |

The Index controllers work as the hands in **PC VR games** (SteamVR Home,
games launched from the PC) and in SteamVR's Test Controller. The **Frame's
own menus** (the Steam library and system menus you see in the headset) are
drawn by the Frame itself with its own controllers, so they never see the
Index controllers, and the Index system button has nothing to open. To get
around: launch games from the PC, or switch a Frame controller on when you
need the Frame's menus.

### Game notes

Games tested with Index controllers on a Frame, and anything that needs doing
differently. Games that use the system button for their menu need another way
in (see [What works where](#what-works-where)).

| Game | Notes |
|---|---|
| VTOL VR | Plays normally. Recentre the seat without the system button: use the recentre option in the cockpit, or the recentre button shown on the back of your hand. The Index hands stay lined up after recentring. |

If a game needs its menu and has no other way in, remap the action in SteamVR:
**Settings > Controllers > Manage Controller Bindings**, pick the game, then
**Custom > Edit This Binding** for the Index controller, and add the
system-button action to another button (e.g. a long press of B or a right
thumbstick click).

### Why the Frame's hand tracking is turned off

SteamVR gives games one left-hand and one right-hand device. The Frame's Steam
Link driver streams its hand tracking to SteamVR as those two hand devices,
even with the Frame controllers switched off, and it connects before the Index
controllers do. The Index controllers are then tracked (an overlay attached to
them follows them) but games don't show them or read their buttons.

There's no switch for this on the Frame itself. It's a SteamVR setting:
**Enable Hand Tracking Passthrough** (`driver_vrlink.enableHandTracking`).
`Setup.bat` turns it off and `Revert.bat` turns it back on. To change it by
hand: SteamVR **Settings**, turn on **Advanced Settings**, then look for
**Enable Hand Tracking Passthrough** on the Steam Link page.

While it's off, Frame hand tracking doesn't reach PC VR games. Run
`Revert.bat` (SteamVR closed) to get it back.

### Testing with an Index headset as the receiver

The Index headset has two Watchman receivers built in, so it can stand in
for the dongles while testing. It's only used as a receiver; nobody wears it.

**Setup changes:**

- Connect the Index headset's breakout box to **power and USB only**. Leave
  the DisplayPort cable unplugged.
- Place the headset in the play area with a clear view of where you'll stand,
  for example on a shelf at head height. The receivers are short-range radios:
  a headset behind the PC or under a desk makes the controllers drop out.
- In step 2, `Setup.bat` should report an Index headset with 2 built-in
  receivers. If it finds none, check the headset has power and USB.
- In step 3, skip pairing if the controllers were already used with this
  Index. They're already paired to its receivers.

**What might go wrong:** SteamVR will see two headsets, the Frame and the
Index. If it picks the Index, you'll get a "headset display not found"
style error, or no image in the Frame. If that happens:

1. Run `Check.bat` straight away, before changing anything, and send the
   report. It lists the installed SteamVR drivers, which shows the Frame
   driver's name.
2. That name lets the setup script tell SteamVR to always use the Frame as
   the headset. Until the script is updated, there's no workaround to try.

**Extra things to note in the checklist:**

- [ ] Which headset SteamVR treated as the main one
- [ ] Any SteamVR error pop-ups (a screenshot is ideal)
- [ ] Whether the controllers stutter or drop out more when you're far from
      the Index headset

### Test checklist

Please note what happens for each:

- [ ] After step 3, SteamVR shows the Frame as the headset *and* two Index
      controllers (green icons)
- [ ] Before calibration: do the Index controllers move at all in-headset
      (even if in the wrong place)?
- [ ] After calibration: do the hands line up with your real hands?
- [ ] Finger tracking (grip a fist, lift single fingers) works in a game that
      supports Index finger tracking
- [ ] Walk around the room for a few minutes. Do the hands drift away from
      your real hands? After the Frame loses tracking (cover the cameras for a
      second), are they still lined up?
- [ ] Any game where the hands are the wrong controller type or bindings are
      wrong (note the game)

### Common problems

| Symptom | Likely cause |
|---|---|
| Index controllers never appear | Not enough dongles, or not paired. Check the report's "Watchman dongles" line. If you're using an Index headset as the receiver, check it has power and USB. |
| Index controllers are tracked (overlays follow them) but don't appear in games and buttons do nothing | The Frame still holds the hand roles. Check `Setup.bat` was run with SteamVR closed (the report's `driver_vrlink.enableHandTracking` line should say `False`), Frame controllers are off, and the Index controllers were switched on after SteamVR started. |
| "Headset display not found" error, or no image in the Frame, with an Index headset plugged in | SteamVR picked the Index as the main headset. Run `Check.bat` and send the report. |
| SteamVR uses an Index/Vive headset mode and the Frame shows nothing | `forcedDriver` set to `lighthouse`. Setup removes it; run Setup again with SteamVR closed. |
| Space Calibrator says "driver unavailable" | Its SteamVR driver didn't load. See [below](#space-calibrator-driver-unavailable). |
| Hands appear in games but far away from your real hands | Space Calibrator isn't running (the `Check.bat` report warns about this). Open it. To have it start with SteamVR, run `Setup.bat` (SteamVR closed). If it is running, the Frame's play area has changed since calibrating: recalibrate (step 4). |
| Controllers appear but are floating far away or rotated | Not calibrated yet, or calibration was too short. Run Space Calibrator again with more rotation; see [Calibration fails](#calibration-fails). |
| Hands line up, then slowly drift | Expected without continuous calibration. Fix a tracker to the Frame and use continuous mode. |
| Settings change doesn't stick | SteamVR was running during Setup. It overwrites the file on exit. |
| Controllers lose tracking in parts of the room | Base station coverage. Check base station placement as you would for an Index. |

### Space Calibrator driver unavailable

Space Calibrator has two parts: the app you click in, and a SteamVR driver
that does the actual moving of the controllers. This message means the app is
running but the driver isn't loaded. Work down this list:

1. **Restart SteamVR.** It only loads drivers when it starts, so a fresh
   install of Space Calibrator needs a restart.
2. **Check SteamVR hasn't blocked it.** After SteamVR crashes it restarts in
   safe mode and blocks add-ons, and they stay blocked. In SteamVR open
   **Settings > Startup / Shutdown > Manage Add-ons** (turn on **Advanced
   Settings** if you can't see it) and switch **Space Calibrator** on. Then
   restart SteamVR.
3. **Or let the script do it:** close SteamVR and run `Setup.bat` again. It
   switches the Space Calibrator driver on and clears the safe-mode block, and
   warns about any other add-on SteamVR has blocked.
4. **Still unavailable?** Start SteamVR, open Space Calibrator once, run
   `Check.bat` and send the report. It lists the installed drivers and any
   add-ons that are switched off or blocked.

### Calibration fails

Note any message Space Calibrator shows; it usually says what was missing.
Then check, in this order:

1. **Right devices picked.** Reference must be a device the Frame tracks (a
   Frame controller); target must be an Index controller. If the lists only
   show Index devices, or only Frame devices, SteamVR isn't running both
   drivers: run `Check.bat` and send the report.
2. **Both tracked the whole time.** In SteamVR's status window, the Frame
   controller and the Index controller must both stay solid (not blinking or
   greyed out) during calibration. The Frame controller loses tracking when
   it's out of the Frame's camera view (behind you, at your hip, covered by
   your hand); the Index controller loses it when your body blocks the base
   stations. Stand facing the base stations, hands in front of your face.
3. **Not slipping.** The two controllers must not move against each other.
   Tape or strap them together if gripping isn't steady.
4. **Enough rotation.** Calibration needs the pair turned through a wide
   range of angles on all three axes, not just moved around. Slow, big
   rotations: tilt, roll and turn, one after the other, for the full time.
5. **Slower calibration speed.** In Space Calibrator's settings, set the
   calibration speed to **Slow** (or **Very Slow**). It collects more samples,
   which copes better with the Frame's tracking being a little noisy.
6. **Try the headset as reference instead.** Set reference to the Frame
   headset, hold the Index controller pressed firmly against the side of the
   Frame, and do the same slow head rotations. Useful if the Frame controller
   keeps dropping tracking.

## License

GPL-3.0, see [LICENSE](LICENSE).
