# Promo video 1.33.0 (voice: vi-VN-NamMinhNeural)

Run from a work folder outside the repo, with `sharp`, `playwright` and
`node-edge-tts` on NODE_PATH and the dev web build served on port 8765
(`flutter build web --release -t lib/dev_entry.dart -o build/webdev`).

1. `say.js`     voice lines from script.json -> voice/
2. `capture.js` game clips frame by frame, with their sound cues -> frames/
   (then each frames/<name>/list.txt -> clips/<name>.mp4 at 30 fps)
3. `cards.js`   animated cards (heroes, bosses, dragons, mounts, end) -> cards/
4. `build.js`   timing, ducked music, effects, subtitles -> out/ 16:9 and 9:16
5. `thumbs.js`  YouTube thumbnails

Finished videos go to store/video/ (git-ignored).
In script.json, `slow` plays a clip at 0.4x and `at` sets a clip's start second.
