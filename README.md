# Sunny TV (Android TV first)

Lightweight free Indian live-TV app. Flutter, HLS via ExoPlayer (`video_player`).
Only dependencies: `video_player`, `path_provider`. No analytics, no ads, no background services.

**Status: UNTESTED.** The code was written and reviewed by hand but has never been compiled or run.
Expect to paste build errors back for fixing.

## Get the APK (no software to install)
1. Create a free account at github.com and a **public** repository (e.g. `sunny-tv`).
2. Upload everything from this folder (drag the contents into "Add file > Upload files").
   - If the `.github` folder is missing afterwards: "Add file > Create new file", name it
     `.github/workflows/build-apk.yml` and paste the contents of `build-apk.yml`.
3. Open the **Actions** tab > "Build Sunny TV APK" > **Run workflow** (it also runs on every push).
4. After ~5-10 minutes open the finished run, download the **sunny-tv-apk** artifact, unzip it.
5. Use `app-armeabi-v7a-release.apk` (runs on 32- and 64-bit TVs). If it refuses to install, try `app-arm64-v8a-release.apk`.

## Install on the Mi TV 5X
- Copy the APK to a USB stick, plug into the TV, open a file manager app, tap the APK.
  When asked, allow "Install unknown apps" for that file manager.
- Or with ADB: enable Developer options > Network debugging, then
  `adb connect <tv-ip>:5555` and `adb install -r app-armeabi-v7a-release.apk`.
- Uninstall any time: Settings > Apps > Sunny TV > Uninstall (or `adb uninstall com.sunnytv.sunny_tv`).
  The app only asks for the INTERNET permission and cannot touch system software.

## Controls
| Action | Remote |
|---|---|
| Move | D-pad |
| Open channel | OK |
| Favourite on/off | **Hold OK** (or Info/Menu key; `F` on a keyboard) |
| Next / previous channel (while watching) | Up / Down |
| Show / hide channel info | OK |
| Back | Back |

## Updating channels without rebuilding
Edit `channels.json` in your GitHub repo. The app downloads it at startup, validates it, caches the last
valid copy, and works offline with the cached/bundled one. Favourites are stored by channel `id`, so keep ids stable.
Rules: `schemaVersion` 1, unique `id`, `https` URLs only, category in news/movies/entertainment/sports/music,
language in marathi/hindi/english. Invalid entries are skipped; an invalid file is ignored entirely.

## Channel trust levels (field `trust`)
- `official`: host belongs to the broadcaster, a government site, or its FAST/syndication partner.
- `community`: listed in the iptv-org index, but the host does not clearly identify the broadcaster.
- `relay`: third-party re-stream of a free-to-air channel (mostly DD channels and some Marathi channels).
Remove `relay`/`community` entries if you only want official sources. **No stream was tested live by the author.**

## Measuring on the TV
- APK size: `ls -l` the file (target < 20 MB).
- Memory while playing: `adb shell dumpsys meminfo com.sunnytv.sunny_tv` -> "TOTAL PSS" (target < 200 MB).
- Installed size: `adb shell dumpsys diskstats` or Settings > Apps > Sunny TV.
