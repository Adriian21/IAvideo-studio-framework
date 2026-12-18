---
name: construction-timelapse
description: "Turn a daytime 9:16 photo of a finished building into a viral construction timelapse: reverse-generated stage images, start/end-frame clip prompts, continuity/light QA, ffmpeg minterpolate slow-motion, and short-form packaging tips (hook, captions, CTA, loudness, disclosure). Model-agnostic; works with Google Flow, Veo, Kling or any tool that accepts reference images and start/end frames."
---

# Construction timelapse (viral short)

Adapted from `thenecohub/construcao-viral` (MIT, © 2026 TheNecoHub). This
version is model-agnostic, language-neutral and keeps only reusable prompts,
QA gates and packaging tips. For the Claude Desktop + Google Flow automation
(browser steps, downloads, Kokoro pt-BR assembly) install the optional upstream
skills `construcao-viral` and `construcao-viral-finalizar`.

## Pipeline at a glance

```
Finished building photo (9:16, daytime, "Etapa 05")
  -> 4 intermediate images generated in REVERSE (04, 03, 02, 01)   free/cheap
  -> QA gate: fixed scenario, same light, continuity, workers      free
  -> 4 eight-second clips with START/END frames (01->02 ... 04->05) costs credits
  -> slow each clip to ~15 s with ffmpeg minterpolate
  -> assemble: hook, captions, CTA, slow zoom, music, narration   ffmpeg
  -> >60 s vertical video + optional cover image + post text
```

The gate is the important part: **fix images before spending video credits**.

## Inputs and settings

- Base image: the finished main building, **9:16**, **daytime**, clear sky. If
  it is night/sunset, convert first:
  `Make a daytime version of this image. Same main building, same camera angle, same framing, same background. Bright midday daylight, blue sky with a few clouds, every interior and garden light off, no sunset colours, no night.`
- Generate images in reverse order from the base image so geometry does not
  drift: `Etapa 04`, then `03`, then `02`, then `01`. The base image is
  `Etapa 05`. Numbers follow time, not generation order.
- Video settings per clip: vertical 9:16, 8 s (or 10 s), 720p, one clip per
  pair, **start frame + end frame** (Frames/interpolation mode). If the chosen
  model cannot take both start and end frames, stop instead of generating
  free-running clips.

## 1. Stage-image prompt

Use one single-line prompt (no line breaks if the UI sends on Enter). Replace
nothing except model/UI-specific labels.

```text
You are my image production assistant for a construction time-lapse in vertical 9:16. Work autonomously. Do not ask me anything except the single checkpoint at the end of PHASE 1.

THE MAIN BUILDING
Look at the attached base image and identify the one main construction in focus: the building that is most central, largest and sharpest, whatever its type (house, mansion, apartment building, tower, townhouse, commercial building). Everything else (neighbouring buildings, street, walls, vegetation, hills, sea, sky) is context and stays exactly as it is in every stage. Base everything only on what is really in the image: never invent a feature the building does not have and never drop one it has.

THE SEQUENCE
Five stages in chronological order, all in bright daylight:
Etapa 01 = empty lot. Etapa 02 = foundations. Etapa 03 = concrete structure. Etapa 04 = closed and painted. Etapa 05 = the attached base image (the finished building).

PHASE 1 - THE 4 IMAGES (no video in this phase)
1. Rename the attached base image asset to "Etapa 05".
2. Generate in reverse order: Etapa 04, then Etapa 03, then Etapa 02, then Etapa 01. Each image is the next stage with part of the work undone, so geometry never shifts.
3. References for each image: always "Etapa 05" (camera, framing, street, neighbours, landscape, sky, exact footprint/height/shape), plus the next stage image. Anything present in the next stage that the description does not undo must stay in exactly the same position.
4. Settings: reference-image model, vertical 9:16, one image per stage, no variations, no grid, no collage.
5. Locked in every image: same camera angle, framing and focal length as base; same street, neighbours, landscape and sky; same bright direct sunlight, sun position, shadow direction, blue sky and contrast; never overcast, hazy, grey or flat light. Photorealistic. No text, watermark or logo.
6. Name the results "Etapa 04", "Etapa 03", "Etapa 02" and "Etapa 01".

STAGE DESCRIPTIONS
Etapa 04 - Closed and painted, about 80% done. Exterior finished as in the base image: walls rendered and painted in the base colours, cladding fitted where shown, windows, doors and railings installed, every external feature built but unused (pool empty). Metal scaffolding still standing on one side. Bare soil and stacked materials, no lawn, no plants, no gate or fence shown in the base image. Two or three workers in high-visibility vests and helmets.
Etapa 03 - Concrete structure, about 50% done. Reinforced concrete structure of every floor finished: bare grey columns and slabs, first masonry walls between columns, scaffolding across the front, any pool/basement as bare concrete shell, any garage as bare slab, no doors, windows, glass or paint, bare earth, stacks of timber, bricks and steel bars. Five or six workers, one on the scaffolding.
Etapa 02 - Foundations, about 20% done. Lot cleared: graded bare earth, wooden formwork and steel rebar for footings and first short columns, planks and steel bars stacked near the street, small excavator parked at the side. Four workers on the formwork. No walls yet.
Etapa 01 - Empty lot, abandoned, covered with tall weeds, bushes and small trees, uneven ground, exactly where the main building stands in the base image. No construction, materials, machines, workers or scaffolding. Keep street, walls and neighbours.

CHECKPOINT (end of PHASE 1)
Group "Etapa 01" to "Etapa 05" into a Collection named "Etapas". Write one line naming the main building you identified, show a table (stage | asset name | one line describing only what really appears in each image) and list the 4 clips with start/end frames. Then STOP and wait for my "ok". Generate no video before my "ok".
```

## 2. Image QA gate (do this before any video credit)

Open the five images in order and judge each criterion. Do not trust the
model's checkpoint text; check the pixels (features can be hallucinated in the
text/table). Zoom on small workers if needed.

1. **Fixed scenario**: street, neighbours, skyline, framing and the main
   building's footprint/height/shape must not move between images.
2. **Same light**: every image in bright daytime, sun/shadows same side,
   clear blue sky, no dusk/night/artificial lights/overcast. Fix request:
   `direct bright sunlight, clear blue sky and sharp shadows exactly like Etapa 05`.
3. **Continuity**: everything present in stage N reappears in N+1 in the same
   place (check pairs 01->02, 02->03, 03->04, 04->05 and roofline height across
   03, 04, 05).
4. **Workers**: visible in stages 02, 03 and 04; absent in 01 and 05.

Regenerate a rejected stage (free/cheap):

```text
Regenerate "Etapa 0X" only. Use "Etapa 0Y" and the base image "Etapa 05" as references. Keep the exact same camera angle, framing, street, neighbouring buildings, background and daylight. Only the construction state changes. Everything built in "Etapa 0X" must also exist, in the same position, in "Etapa 0Y". Keep the workers in high-visibility vests and helmets on site.
```

After regenerating stage X, re-check pair (X-1)->X; regenerate X-1 if needed
and cascade backwards. Try up to 4 fixes per stage with different strategies:
(1) change references/order; (2) rewrite using the exact failed criterion;
(3) regenerate the neighbouring stage too; (4) regenerate from Etapa 05 with
the shortest possible request. If a minor defect remains (e.g. one worker out
of place), pick the best version and record it; if scenario/light fails, stop
and report.

## 3. Clip prompt (after the "ok")

For each pair (01->02, 02->03, 03->04, 04->05), use START and END frames. Run
the same prompt for every clip, replacing `[ACTION]` with that clip's line:

```text
Fast construction time-lapse filmed by a drone locked on a tripod, months of work compressed into eight seconds. The camera never moves, zooms, pans or rotates. The scene transforms continuously from the first frame to the last, showing as many distinct construction steps as possible inside the eight seconds: [ACTION]. The work advances visibly every fraction of a second: each step is clearly readable before the next one begins, and the build never pauses, never holds on one state and never lingers on the finished result. Throughout, workers in high-visibility vests and helmets move quickly across the site, carrying materials, climbing the structure and operating machinery, and they stay sharp and clearly defined at all times, with no motion blur, no smearing and no ghosting. Bright daylight from the first frame to the last: the sun stays high, shadows sweep quickly across the ground, clouds race across the sky. The street, the neighbouring buildings and the landscape behind stay exactly the same. This clip will be slowed down in editing, so the motion has to survive it: hold one constant, even pace from the first frame to the last, with no speed ramps, no sudden jumps, no stutter, no strobing and no flicker. Nothing teleports or pops into existence: every column, wall, tile, panel and plant is carried in, grows or is assembled progressively across consecutive frames. Clouds drift steadily and shadows move smoothly. The clip ends exactly matching the last frame. Photorealistic, continuous, no cuts, no transitions, no text, no subtitles, no logos, no music, no speech. Never night, never dusk, never sunset, no artificial lights.
```

`[ACTION]` per clip:

- **Clip 01 (01->02)**: workers arrive and clear weeds/bushes; small excavator removes roots and pushes soil; ground graded smooth; truck unloads planks and steel bars; trenches dug and rebar tied; first formwork nailed and short columns rise.
- **Clip 02 (02->03)**: rebar cages and ground-floor formwork; mixer pours columns and ground-floor slab; formwork stripped revealing bare concrete; scaffolding bolted across front; upper floors formed and poured floor by floor to the building's height; first masonry walls between columns; pool/basement dug if the base image shows them.
- **Clip 03 (03->04)**: blocks close walls between columns; walls rendered and plastered; pool shell, terraces, balconies, outdoor stairs and railings built; window frames, glass and doors installed; facade finishes/cladding fitted; facade painted in base colours while part of scaffolding comes down.
- **Clip 04 (04->05)**: last scaffolding removed; materials cleared, ground swept/washed; front wall/fence/gate built and hung if shown; garden soil, turf and plants; pool filled if shown; workers pack up and leave the finished building.

## 4. Optional cover prompt

Use the finished base image as the only reference. Text/language is yours to
customize (the upstream example uses Portuguese "Você compraria ESSA CASA?").

```text
Vertical 9:16 social media cover, photorealistic. Use the attached image "Etapa 05" as the only reference: the same finished main building with its exact shape, materials and features, the same road and surroundings. Change the light to warm golden-hour sunset: low warm sun near the horizon at the top right, soft orange and blue sky with clouds, warm glowing interior lights in the windows, long soft shadows. Make the framing aerial and dramatic: the building in the lower centre of the frame, a winding road curving around it, forest behind. Keep the top third clear for text, slightly darkened. Add the text exactly as written: first line "YOUR HOOK" in large white bold rounded sans-serif with thick black outline; below it a red brushstroke banner with "SECOND LINE?" in large yellow bold sans-serif with black outline. Add a thick red arrow with white outline pointing from the text toward the most visible upper terrace or roof feature of the building. No watermark, no logo, no other text.
```

If the text renders wrong, generate the cover without text/arrow and add them
afterwards in ffmpeg or PIL with Poppins Bold. Retry at most twice.

## 5. Slow each clip to ~15 s (ffmpeg)

Use the real file duration from `ffprobe`:

```bash
python3 scripts/slowmo.py "Clipe 01.mp4" "Clipe 01 - 15s.mp4" \
  --target 15 --width 1080 --height 1920
```

Equivalent raw command (factor = `15 / real_duration`):

```bash
ffmpeg -hide_banner -loglevel error -i "input.mp4" \
  -vf "setpts=FACTOR*PTS,minterpolate=fps=30:mi_mode=mci:mc_mode=aobmc:me_mode=bidir:vsbmc=1,scale=1080:1920:flags=lanczos" \
  -c:v libx264 -crf 18 -preset medium -pix_fmt yuv420p -an -y "Clipe 01 - 15s.mp4"
```

Tips:
- `minterpolate` is slow (~2-3 min per 8 s clip on CPU); running clips in
  parallel is fine. Do not replace it with `blend` unless you want ghosting.
- Output is ~14.8 s; that is acceptable for a 4-clip >60 s cut.
- If the slowed clip looks like wax, generate 10 s clips instead (factor ~1.5).
- If input is already 1080x1920, pass `--no-scale`.

## 6. Edit, narration and packaging tips

- **Hook 0-3 s**: big bold text in the top third (two short lines) with an
  entrance pop; first line should be the question/hook, final frame repeats it
  as CTA (e.g. "Follow and comment: would you live in this house?").
- **Captions**: max 2 words per block, bold white with thick black outline,
  bottom third, synced to the narration.
- **CTA**: on the final 3-4 s freeze of the finished building, show CTA text
  plus an arrow pointing toward the follow/comment area; a subtle wiggle helps.
- **Motion**: one continuous slow zoom over the whole video (1.0x to 1.25x)
  toward the building; opening "punch" zoom + flash + blur only on the first
  ~0.6 s (applying blur to the full timeline is very slow).
- **Pacing**: narration at ~2.9 words/sec. For a ~13.9-14.5 s line use ~41-43
  words; measure the real TTS duration before assembling; if a line is long,
  shorten the text, never speed up the voice. Avoid gaps >2 s.
- **Script**: 4 short lines, one per clip, each describing what is on screen +
  a new invented story premise about the lot (no real names/cities/people; do
  not mention features the building does not have). Keep a
  `historico_roteiros.txt` so every video has a different premise, conflict,
  opening and ending. Line 5 is the CTA.
- **Audio**: voice normalized around -16 LUFS; music at -30 LUFS (well under
  voice), fade-out ~2.5 s; opening SFX optional (~0.5 s). Only use music you
  have a license for.
- **Delivery**: 1080x1920, 30 fps, H.264 yuv420p + AAC; verify `ffprobe`
  duration (>60 s) and extract 4 check frames (0.25 s opening effect, ~1.5 s
  hook, mid-video caption, final CTA/arrow).
- **Disclosure**: the construction never happened; label the post as
  AI-generated on the platform (e.g. TikTok's AI-generated content setting) and
  do not invent price, area or location in the caption.

## Troubleshooting

| Problem | Fix |
|---------|-----|
| House appears all at once | Stages too far apart: regenerate the middle image with more work done |
| Clip almost static | Stages too similar: regenerate the middle image with less work done |
| Clip darkens or lights turn on | Add `bright midday daylight in every frame, never night, no lights on` |
| Workers deformed | Add `workers seen from far above, small in the frame, no close-up of faces` |
| Clip mushy/overloaded | Remove one or two steps from that clip's `[ACTION]` |
| Wax-like motion after slowing | Generate 10 s clips so the slowdown factor is ~1.5 |
| Slowed clip takes long | Normal: `minterpolate` is CPU-heavy; keep it, do not use `blend` |
| Narration overflows clip | Shorten that line; never increase voice speed |
| Cover text wrong | Generate cover without text and overlay text + arrow with Poppins Bold |

## Limits and honesty

- This produces a construction that never happened: disclose AI generation.
- Google Flow UI and model availability change often; verify model names and
  costs in the UI before spending credits. Images are usually free/cheap;
  video clips consume credits.
- The upstream repo automates Flow through Claude Desktop's internal browser
  and includes a fixed promotional footer/CTA; this curated skill does not.

Attribution: based on `thenecohub/construcao-viral` (MIT, © 2026 TheNecoHub).
See `THIRD_PARTY_NOTICES.md` in the framework repo.
