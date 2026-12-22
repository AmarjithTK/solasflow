# SolasFlow 8.3.2 — Play Store release plan

## Scope

- **Include:** fullscreen focus redesign, native floating pill, speaking clock, timer, stopwatch, widgets, committed Malayalam studio voices.
- **Exclude from 8.3.2:** uncommitted Routine-alert WIP and incomplete English studio-audio WIP.
- **Target:** Android Play closed testing, signed AAB, versionCode `6100`, versionName `8.3.2`.

---

## 1. Store listing

### Title

`SolasFlow: Speaking Clock`

### Short description (≤80 chars)

`Speaking clock, timer & stopwatch with offline Malayalam voices.`

### Full description draft

SolasFlow is a speaking clock, focus timer, and stopwatch that talks to you — offline.

**Speaking clock**
Hear the time at your chosen interval in clear Malayalam voices. Optional motivational quotes can follow each announcement.

**Focus timer**
Start 5–90 minute presets or run chains like Pomodoro 25-5×4. Get spoken time-remaining updates while you work.

**Fullscreen focus**
A distraction-free time display that can dim, stay awake, and hide controls. Use it as a bedside or desk clock.

**Floating mini-timer**
Keep a live timer or clock pill over other apps while you study.

**Home screen widgets**
A live ticking clock, timer presets, and a speech on/off toggle right on your launcher.

**Voice routine reminders**
Optional Malayalam voice prompts at fixed daily times for meals, snacks, and bedtime. Turn each group on or off in the Routine tab.

Also included:
- Stopwatch with laps
- Ambient rain, waterfall, fire, and stream sounds
- Night quiet hours
- Light and dark themes
- Offline Malayalam studio voices

No account. No ads. No tracking. Everything stays on your phone.

### Feature graphic

- 1024×500
- Dark background
- Huge clock digits
- Sound-wave accent
- Tagline: “A clock that speaks to you.”

### Screenshot list

1. Clock tab hero with “Announce every 30 min”
2. Fullscreen focus, dark + dimmed
3. Timer tab with presets and “Announce every 1 min”
4. Floating pill over another app
5. Routine tab “NEXT UP” card
6. Home screen with Live Clock + Timer Presets widgets
7. Voice picker showing Aoede/Kore/Puck/Charon
8. Optional day summary or chain mode

---

## 2. Play Console declarations

### Foreground service: timer/TTS service

- **Feature:** keeps timer/stopwatch/clock speech running while the screen is locked.
- **Why specialUse:** the service must continue running while the app is backgrounded so spoken time and timer alerts remain reliable.
- **User impact if deferred/interrupted:** timers and spoken clock announcements stop or become delayed when the screen turns off.
- **Demo video:** start a timer → lock screen → spoken countdown and completion notification arrive on time.

### Foreground service: floating pill

- **Feature:** shows a live mini timer/clock over other apps.
- **Why specialUse:** the pill must stay visible while the user is in another app.
- **User impact if deferred/interrupted:** the floating timer disappears or stops updating.
- **Demo video:** enable Ultra small mode → pill floats over another app → tap to restore fullscreen.

### Display over other apps / SYSTEM_ALERT_WINDOW

- **Feature:** floating mini timer pill.
- **Trigger:** user taps the pill button in fullscreen focus.
- **Behavior:** Android opens the system “Display over other apps” screen only after the user chooses Continue.
- **If denied:** the app shows a one-line hint and stays in normal fullscreen.

### Battery optimization exemption

- **Feature:** reliable long background timer and speech sessions.
- **Trigger:** user starts their first timer, clock, or stopwatch.
- **In-app rationale:** “Allow SolasFlow to ignore battery optimizations so timers and speech keep working while the screen is off.”
- **If declined:** the app still works, but background reliability may vary by device.

---

## 3. Privacy policy draft

Publish at: `https://atherpulse.in/privacy`

SolasFlow does not collect, transmit, or share any personal data.

### Data stored on your device

SolasFlow stores the following data locally on your device:

- App settings and preferences
- Timer, stopwatch, and clock state
- Optional session history and study tags
- Optional daily goals and routine-alert state
- Preferred voice and language settings

This data never leaves your device.

### Permissions

SolasFlow requests the following permissions only when needed:

- **Notifications:** show timer and clock alerts while the app is in the background.
- **Foreground service:** keep timers and speech running while the screen is off.
- **Display over other apps:** show the optional floating mini timer.
- **Battery optimization exemption:** improve background reliability for long timer sessions. Requested only after you start a timer, clock, or stopwatch.
- **Wake lock:** keep the screen awake in fullscreen focus mode.
- **Receive boot completed:** restore an active timer session after a device reboot.

You can revoke these permissions at any time in Android system settings.

### Data sharing and analytics

SolasFlow contains:

- No analytics
- No crash reporting SDKs
- No advertising
- No accounts
- No cloud sync
- No third-party data sharing

### Backup and deletion

SolasFlow disables Android cloud backup and device-transfer backup for app data. To delete all local data:

- Uninstall SolasFlow, or
- Use Android Settings → Apps → SolasFlow → Storage → Clear storage

### Contact

For questions about this policy, contact: `support@atherpulse.in`

---

## 4. Data safety form

- **Data collected:** No
- **Data shared:** No
- **Data encryption in transit:** N/A
- **Data deletion:** App data can be deleted by uninstalling the app or clearing app storage.
- **Independent security review:** No

---

## 5. Release checklist

### Code and build

- [x] Clean release worktree created from `1b2b7c7`
- [x] Version bumped to `8.3.2+6100`
- [x] Exit health-check resurrection fixed
- [x] Battery-optimization prompt moved to first timer/clock/stopwatch run
- [x] First-run defaults softened
- [x] Floating-pill pre-permission dialog added
- [x] Android per-app language support added
- [x] Floating-pill strings localized
- [x] Floating-pill clock format uses system locale
- [x] Header touch targets raised to 44dp
- [x] Blocking `SharedPreferences.commit()` replaced with `.apply()`
- [x] `flutter analyze lib` clean
- [x] `app-arm64-v8a-release.apk` builds successfully
- [ ] Back up upload keystore off-machine
- [ ] Verify Play App Signing key state
- [ ] Build full-ABI AAB
- [ ] Verify AAB badging: `versionCode 6100`, `versionName 8.3.2`
- [ ] Verify AAB contains no English WIP assets
- [ ] Verify AAB contains no Linux-only Sherpa runtime (or accept 9 MB size cost)
- [ ] Record artifact SHA-256 in agent-actions

### Store content

- [ ] Host privacy policy at `https://atherpulse.in/privacy`
- [ ] Add privacy-policy link in Settings
- [ ] Add support email link in Settings
- [ ] Prepare feature graphic
- [ ] Prepare 4–8 screenshots
- [ ] Finalize store title, short description, full description
- [ ] Complete Data safety form
- [ ] Complete content rating questionnaire
- [ ] Set target audience: 13+, not child-directed
- [ ] Complete foreground service declarations ×2
- [ ] Complete Display-over-other-apps declaration
- [ ] Complete battery-optimization justification
- [ ] Create closed-testing track and invite testers
- [ ] Add release notes
- [ ] Upload AAB and roll out

### Device QA gates

- [ ] Foreground 1-minute timer reaches 00:00 accurately
- [ ] Background/Doze 5-minute timer remains accurate
- [ ] App swiped away: timer still finishes
- [ ] Notification permission prompt appears in context
- [ ] Audio on/off works while app alive and swiped
- [ ] Open brings app forward without duplicate activity
- [ ] Exit from notification and header kills process, pill, service, and notification
- [ ] No service auto-restarts ~5 seconds after Exit
- [ ] Floating-pill permission grant/deny
- [ ] Pill live value ticks
- [ ] Pill drag clamps to screen
- [ ] Pill tap restores fullscreen in same mode
- [ ] Recents restore hides pill
- [ ] Task removal hides pill
- [ ] Exit hides pill
- [ ] Pill survives over another app on MIUI
- [ ] Fullscreen entry works from header, cards, and widgets
- [ ] After home-screen fullscreen widget, header fullscreen still works
- [ ] Segmented Clock/Timer/Stopwatch switching preserves running state
- [ ] Options sheet controls work and persist
- [ ] All four widgets add, update, and trigger correctly
- [ ] MIUI battery restrictions set to “No restrictions”
- [ ] Autostart enabled
- [ ] Boot restart does not crash or leave stale notification

---

## 7. Build artifact

- **AAB:** `prerelease/app-release-v8.3.2.aab`
- **SHA-256:** `23b47caaa0c96d7ef0e4e44c212c87b8a6c3bc2a0068bd6e165cfe3c6fe001ab`
- **Size:** 78 MB
- **Version code:** `6100`
- **Version name:** `8.3.2`
- **Package:** `com.atherpulse.solasflow`
- **English WIP assets:** absent
- **Android localeConfig:** present
- **Linux-only Sherpa runtime:** still bundled (deferred size optimization)

## 8. Known deferred work

- Routine-alert Android storage/default/performance/l10n hardening
- English studio-audio completion and on-demand delivery
- Full silent-completion fix when app is swiped away
- Fullscreen focus visible “Focus” affordance
- Settings grouping and version row
- Full CI/AAB pipeline repair
- Feature graphic and screenshot production
- Store listing localization
