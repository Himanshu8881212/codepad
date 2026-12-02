# CodePad commercial

The 38-second launch film, made with [Remotion](https://remotion.dev). Edit it like any React app.

    npm i
    npm run dev                                            # Remotion Studio, live preview
    npx remotion render CodePadPromo out/CodePad.mp4       # 1920×1080, 30 fps

Scenes live in `src/scenes/` (cold open → turn → reveal → voice demo → agents → button map → privacy → end card).
The score in `public/pad.mp3` and `public/beat.mp3` is synthesised with ffmpeg; sound effects are from remotion.media.
