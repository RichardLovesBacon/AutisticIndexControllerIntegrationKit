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
- Recommended: a Vive Tracker (or a third dongle-paired device) fixed firmly to
  the Frame, for continuous calibration (see step 5)

### Steps

1. **Close SteamVR completely.**
2. Double-click **`Setup.bat`**. It backs up `Steam\config\steamvr.vrsettings`,
   enables multiple drivers and the Lighthouse driver, and checks for dongles.
   Anything marked `[WARN]` or `[FAIL]` needs fixing first.
3. Start SteamVR with the Frame connected. The Frame should still be the
   headset. In SteamVR choose **Devices > Pair Controller** and pair each Index
   controller to a dongle (only needed once).
4. Turn off the Frame's own controllers, so SteamVR uses the Index ones for
   left and right hands.
5. Install **Space Calibrator** (free on Steam), then open it from the SteamVR
   dashboard:
   - Reference space: the Frame (headset) or Frame controller
   - Target space: an Index controller
   - Hold the Frame controller and an Index controller together firmly in one
     hand, click **Start Calibration**, and move them slowly in figure eights and
     twists for the length of the calibration
   - If a tracker is fixed to the Frame, use **Continuous Calibration** with
     the headset as reference and the tracker as target. This fixes the drift
     that happens when the Frame recentres itself.
6. With SteamVR still running, double-click **`Check.bat`**. It writes
   `IndexOnFrame-report-<date>.txt` in this folder. Send that file back.

To undo the settings change, close SteamVR and double-click **`Revert.bat`**.
The timestamped `.bak-` copies next to `steamvr.vrsettings` are full backups.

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
| Index controllers never appear | Not enough dongles, or not paired. Check the report's "Watchman dongles" line. |
| SteamVR uses an Index/Vive headset mode and the Frame shows nothing | `forcedDriver` set to `lighthouse`. Setup removes it; run Setup again with SteamVR closed. |
| Controllers appear but are floating far away or rotated | Not calibrated yet, or calibration was too short. Run Space Calibrator again with more movement. |
| Hands line up, then slowly drift | Expected without continuous calibration. Fix a tracker to the Frame and use continuous mode. |
| Settings change doesn't stick | SteamVR was running during Setup. It overwrites the file on exit. |
| Controllers lose tracking in parts of the room | Base station coverage. Check base station placement as you would for an Index. |

## License

GPL-3.0, see [LICENSE](LICENSE).
