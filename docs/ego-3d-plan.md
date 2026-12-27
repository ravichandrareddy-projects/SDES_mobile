# SDES Ego in 3D

## Android 1.8.0

In **More → Ego**, open **3D**, select **Kitsune**, **Volt**, **Nova**, **Reaper** or **Astra** and tap **Save** to use the guardian on real blocks. **Settings & Profile → Testing** remains a separate, interactive rehearsal with the SDES logo.

The native overlay owns the opaque background, Home control, end time and schedule title. The illustration loads from bundled assets after the overlay attaches. Only the selected rig ID, app icon and three cosmetic flags enter the local WebView. A renderer failure or timeout switches to Reaper 2D. The service releases the WebView when the overlay disappears. The 2D scenes use the same native title reveal.

### Phone checks

1. Preview Astra 3D, switch to Reaper 3D, then switch back and check that the correct weapon appears each time. Save Reaper 3D and start a short focus session named Python with a test app selected. Open the test app. Confirm the shield covers it, the three strikes split its icon, and Python becomes the headline.
2. Replay the scene. Confirm the Home button remains accessible throughout. Repeat with the other four 3D guardians and the four 2D guardians and with animation disabled.
3. Use Back and Go to Home separately. Check the launcher appears in both cases. Stop the timer and verify a session-only app is released.
4. For a permanent rule, verify the active title appears during focus and the always-blocked message remains after the session ends.

The following design notes describe future art and renderer options.

## Two original designs

**Astra** is a compact celestial duelist with a porcelain half-mask, a dark indigo flight suit and two floating brass crescents. A turquoise core lights up the inside of the crescents. The hands pull them together into a curved blade for the final hit. The eye line stays on the app tile until the last pose, when Astra turns toward the focus goal.

**Vesper** is an original knight for the second slot. Give the knight broad ivory ceramic shoulder plates, a graphite lattice visor, a short saffron mantle and a two-handed tuning-fork blade. A grounded parry sends a circular shockwave through the tile. The two prongs then snap together to finish the cut. Use this original design unless the user supplies a specific character model for adaptation.

## Choreography for Astra

| Time | Action | Implementation check |
| --- | --- | --- |
| 0–240 ms | Rise and fade from 0% to 100% opacity while growing from 30% size | Fade only the character. The backdrop stays opaque. |
| 240–580 ms | Plant a foot, coil the torso and pull the rear crescent into the right hand | Lock the supporting foot. The shoulder leads the wrist. |
| 580–920 ms | First diagonal strike knocks the tile back | Sync the recoil with blade contact. Keep the icon legible. |
| 920–1,340 ms | Reverse the weight and sweep upward with the second crescent | The tile rotates in depth and a hairline crack appears. |
| 1,340–1,900 ms | Join both crescents, then bring the blade down | Split the tile along the contact plane. Both pieces keep their original UVs. |
| 1,900–2,300 ms | Settle into a quiet finish and look toward the goal | Stop rendering when still. Tap the guardian to replay. |

Avoid camera shake, rapid full-screen flashes and looping motion. Keep the camera fixed in a three-quarter view. In reduced motion, show the final pose immediately.

## Asset and renderer pipeline

1. Make a low-detail Blender blockout and test the silhouette at the actual phone size. Rig the shoulders, elbows, wrists, hips, knees and feet. Add attachment points for both weapons, a crown and trails. Animate the cape with bones. Bake the action and export a self-contained glTF binary with named clips.
2. Use a small native renderer prototype on Android, initially testing Filament with gltfio in a TextureView. Keep the dark view behind the texture. Measure startup, memory and release APK size before committing to the engine. Prepare models off the UI thread. Load once per active shield, release resources on detach and stop all frame callbacks on Home, pause, expiry or cancellation.
3. Use the actual app icon as an in-memory texture on two bevelled meshes. Keep an initial-letter tile as the fallback. Never capture the blocked app's contents. Use simple lighting, a contact shadow and a narrow rim light.
4. Reuse Star trail on the weapon tips, Solar crown on the head and Rift strike on the final contact marker. Keep Aurora on Home. Preserve the existing inventory IDs. Animation and preview events must never spend coins or increment blocked attempts.
5. After Android passes the device checks, port the same GLB and timing markers to the desktop and extension using a locally bundled WebGL renderer. Keep the current SVG as fallback. Preserve the extension's offline behavior. On iOS keep the system-managed shield and put 3D previews inside SDES.

## Acceptance targets

These are proposed targets to measure on the Motorola Edge 60 Fusion.

- The opaque cover and Home button appear on the first shield frame. Check portrait, landscape, gesture navigation, three-button navigation, keyboard open and video behind the shield.
- Aim for 60 fps with a lower-detail 30 fps option. Start with at most 20,000 triangles, two 1024 px texture atlases and 3 MB per character. Measure cold and warm starts separately.
- Reopen a blocked app 20 times. Verify stable memory, a single attempt per opening and zero rendering after the final pose. Interrupt each hit with Stop, Home and timer expiry.
- Force a missing asset and renderer failure. Verify the existing 2D view still works. Test animation off, large text, an overnight session and mode changes during a session.
- Keep 3D opt-in until the physical phone passes. Make a short side-by-side recording of the two renderers before deciding on the default.
