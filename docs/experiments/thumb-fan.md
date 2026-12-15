# Thumb Fan launcher spec

Working copy of the spec from 2026-12-12. The original (with comments) is the
[Thumb Fan launcher spec](https://claude.ai/artifact/HzWfkinn2GdVGchtypDctb);
the screens are in the [launcher mockups](https://claude.ai/artifact/5FMVFrnnNgMJB3qhbDDgpp).
Code: [`FeatureCreep/Experiments/ThumbFan/`](../../FeatureCreep/Experiments/ThumbFan/).

Thumb Fan (a working name) is a one-handed iPhone launcher: you sweep your
thumb from a screen corner, a fan of apps opens along the arc, and each app you
cross gives one haptic tick. Let go and the app under your thumb opens, so one
tick could mean Camera and two or three ticks another app, without looking.

## Concept and user flow

The goal is to open your most-used apps by feel, in under a second, with the
phone in one hand. iOS doesn't let an app own a system-wide corner swipe, so
the fan lives inside the app and the app is brought up by a system shortcut
first (see Ways in).

1. You trigger the launcher, for example by pressing the Action button.
2. The launcher opens straight into a dimmed screen with the fan anchored in the corner under your thumb.
3. You drag your thumb along the arc. Each slot you enter gives one tick and lights up.
4. You lift your thumb. The highlighted app opens.
5. To back out, you slide back to the corner and lift; nothing opens.

The ticks matter more than the visuals: after a week of use you should be able
to count ticks without looking at the screen.

## What iOS allows

| Need | What iOS allows | Effect on the design |
|---|---|---|
| Corner swipe from anywhere | Not possible. Third-party apps can't capture system-wide edge or corner gestures. | The fan only works once the launcher app is on screen. |
| Replace the Home Screen | Not allowed. [Guideline 2.5.8](https://developer.apple.com/app-store/review/guidelines/): apps that create alternate home screen environments are rejected. | Present it as a quick launcher, not a home screen. |
| Haptic tick per slot | Yes. [`UISelectionFeedbackGenerator`](https://developer.apple.com/documentation/uikit/uiselectionfeedbackgenerator) is made for moving through discrete values; SwiftUI has `.sensoryFeedback(.selection, …)`; Core Haptics for custom patterns. | One selection tick per slot crossed. |
| Open another app | Only through that app's URL scheme or universal link with `UIApplication.open`, or by running a user's Shortcut (`shortcuts://run-shortcut?name=…`, [Apple guide](https://support.apple.com/guide/shortcuts/apd624386f42/ios)). No opening by bundle ID. | Each slot stores a URL or a Shortcut name, not just "an app". |
| Check if an app is installed | `canOpenURL` is deprecated in iOS 27, and its allow-list drops to 25 schemes for apps built for iOS 27 ([summary](https://blakecrosley.com/blog/canopenurl-deprecated-ios-27)). | Just try `open` and show an error if it fails. |
| Open Camera | Camera has no documented public URL scheme. | Camera slot runs a Shortcut with an Open App action. |

Running a Shortcut by URL will likely flash the Shortcuts app for a moment
before the target app opens. That needs testing on the iPhone 17 before
committing to it.

## Ways in

The Action button is the best way in on the iPhone 17: one press opens the
launcher with the fan already showing. The others are backups or for phones
without the button.

| Trigger | How it works | Notes |
|---|---|---|
| Action button | A control from the app, using an `OpenIntent`, assigned to the button ([Apple: controls](https://developer.apple.com/documentation/widgetkit/creating-controls-to-perform-actions-across-the-system)). | Fastest. The press is a single press, so the swipe happens after the app appears. |
| Control Center or Lock Screen control | The same control placed there. | Works from the Lock Screen; the target app may still ask for Face ID. |
| Back Tap | Settings > Accessibility > Touch > Back Tap runs a Shortcut that opens the launcher ([Apple](https://support.apple.com/111772)). | Double or triple tap on the back; easy for one hand, sometimes fires by accident. |
| Home Screen icon or widget | Tap the icon or a small widget placed in the thumb's corner. | Always available, but needs a look at the screen. |
| Siri or Spotlight | "Open Thumb Fan". | Rarely the fast path. |

Camera Control on the side of the iPhone 17 is meant for camera apps, so it
isn't a realistic trigger here.

## Gesture and haptic design

Select by the thumb's angle around the corner, not by distance, so a natural
sweep moves through the slots in order and each slot gives exactly one tick.

**Fan layout**

- A quarter circle centred on the bottom corner, sized to the thumb's reach (to be tuned on the device).
- 4 to 6 slots spread evenly across the 90 degrees, so roughly 15 to 22 degrees each.
- Each icon keeps at least a 44 by 44 point target, Apple's usual minimum.
- A dead zone near the corner (about the first fifth of the radius) where nothing is selected.

**Ticks**

- Call `prepare()` on touch down so the first tick isn't late.
- One `selectionChanged()` each time the thumb enters a new slot, in either direction.
- Add a small overlap at slot edges (about 3 degrees) so a thumb resting on a boundary doesn't tick twice.
- A firmer single tap (impact feedback) when the app opens, and a soft double buzz on cancel, so open and cancel feel different from selecting.
- Fire the haptic on the touch event itself, never after an animation finishes.

**Release and cancel**

- Lift inside a slot: open that app.
- Lift in the dead zone or after dragging back to the corner: cancel.
- The whole screen is active (changed 2026-12-15, for eyes-free use): past the dead zone, the angle from the corner picks the slot however far the thumb goes. The corner is the only cancel.

**Left and right hand**

- Bottom-right corner for the right thumb, bottom-left for the left, mirrored layout with slot 1 always nearest the screen edge.
- Whether to pick the corner in settings or detect it from where the first touch lands is an open question.

## App selection and configuration

Because iOS gives apps no list of installed apps, each slot is set up by hand
with a name, an icon and a way to open it.

- **Slot list:** an ordered list of 4 to 6 slots; drag to reorder, since order is what the ticks count.
- **Open with a link:** pick from a built-in list of common apps with known URL schemes, or paste a link yourself.
- **Open with a Shortcut:** type the name of a Shortcut you made (for example one with a single Open App action). This covers Camera and any app with no link.
- **Test button:** each slot has a Test button that opens the target, so a broken link shows up during setup, not mid-swipe.
- **Look:** an SF Symbol or emoji plus a colour per slot; the app can't read other apps' real icons.
- **Hand and size:** corner choice and a fan size slider, with a live preview.
- **Storage:** settings saved on the device only, with no account.

## Accessibility

The launcher must still work when ticks can't be felt or the fan can't be
seen, because it replaces a familiar tap with a gesture.

- **VoiceOver:** the fan becomes a list of buttons in slot order, each read as "Slot 2, Instagram". A custom rotor or swipe up and down can move between slots.
- **No haptics:** if the phone's System Haptics are off or unavailable, slots still highlight clearly and can play a short sound.
- **Reduce Motion:** the fan appears without the spring animation.
- **Larger Text and contrast:** labels follow Dynamic Type; the highlight doesn't rely on colour alone (it also scales and outlines the slot).
- **Motor control:** an option for bigger slots with fewer apps, and a setting to tap a slot instead of swiping.
- **Switch Control and Voice Control:** every slot is a plain button with a name, so both work without extra code.

## App Store review risks

The main risk is being read as a home screen replacement; a personal build
through TestFlight carries none of these risks.

- **2.5.8, alternate home screens:** describe and design it as a quick launcher you open on purpose, never as a home screen, and avoid an icon grid that looks like one.
- **4.2, minimum functionality:** a launcher that only opens links could look thin; the haptic fan, setup screen and accessibility work are what make it more than that.
- **Third-party names and icons:** don't ship other companies' logos; use symbols and let the user type names.
- **Shortcuts reliance:** a reviewer may not have the Shortcuts you rely on, so the app needs a working demo with no setup, such as slots that open Settings or Safari.

## MVP scope

The first build proves one thing: that opening apps by counting ticks feels
faster than tapping icons.

**In**

- [x] Fan screen with 4 slots, right thumb, bottom-right corner
- [x] One selection tick per slot, firm tap on open, cancel in the dead zone
- [x] Slots set by link or Shortcut name, with a Test button
- [x] Action button via the "Open Thumb Fan" App Shortcut (Settings → Action Button → Shortcut → Feature Creep); opens the app straight to the fan
- [ ] Action button and Control Center *control* (needs a widget extension target; see "Extensions" in AGENTS.md)
- [x] Haptic settings: style and strength for tick, open and cancel, with a Try button each
- [x] VoiceOver list of slots

**Later**

- Left-hand mirroring, fan size slider, Back Tap guide, Lock Screen control, sounds, more slots, App Store release.

## Decisions in the first lab build

Choices the code made for the open questions below, so they can be tested on
the phone and changed:

- It's a Feature Creep experiment on internal TestFlight, not an App Store app.
- The fan is open as soon as the screen appears; the thumb can start anywhere.
- The slot under the thumb wins, not the tick count (sweep to 3 and back to 2 opens slot 2).
- It opens on release, with no hold.
- Right hand only. 2 to 6 slots; defaults are Camera (Shortcut "Open Camera"), Messages, Maps, Music.
- Slot centres sit on a radius of 59% of the screen width (max 260 pt), dead zone 25% of that, whole screen active past the dead zone, 3° hysteresis at slot edges.

## Open questions

1. Is this for your own phone only (TestFlight), or for the App Store?
2. What should it be called? Thumb Fan is only a placeholder.
3. Is your Action button free for this, or already set to something you use?
4. If you sweep to slot 3 and back to slot 2, should slot 2 open? The spec assumes the slot under your thumb wins, not the tick count.
5. Should the fan be open the moment the launcher appears, or should you swipe from the corner inside the app first?
6. Which apps go in the first slots, and is Camera always slot 1?
7. Right hand only at first, or both from the start?
8. Open on release, or after a short hold on the slot?
9. Is a brief flash of the Shortcuts app acceptable for slots like Camera?

## 2026-12-16: swipe anywhere replaces the fan

Mockups: row B of the "Thumb Fan launcher mockups" canvas. The fan around the
bottom-right corner is gone. Touch down anywhere; slots line up along a lane
from that point, and distance travelled along the swipe direction picks the
slot (28 pt before slot 1, then one slot and one tick per "Distance per slot",
72 pt by default, 48–120 in Settings). Past the last slot keeps the last one;
sliding back to the start and lifting cancels. Direction is a setting: Auto
(start on the right half and slots run left, on the left half they run right,
so either hand works), Left, Right, Up or Down. Code: `SwipeLayout.swift`.
