# Dash

Spend Project Brutality's dash meter on more than the dash: Dash Slide keeps a slide going, Dash Roll chains a First Person Rolling roll into another, and Dash Punch hits as hard as PB's dropkick.

## Requirements

- Project Brutality staging (tested: `project_brutality-PB_Staging-11-1-26.pk3`). Load Dash after it.
- UZDoom 5.0.3, the engine Project Brutality staging needs.
- Dash Roll needs First Person Rolling.

## The meter

Every move here spends PB's own dash meter, exactly as PB's dash does. A full meter holds two charges, and each move uses one. A charge refills in about 0.5 s; using one from a part-filled meter empties it, and it refills completely before the next. PB's dash screen effect, sound and shake play with each move.

## Dash Slide

- Slide as Project Brutality does: Crouch while running.
- Mid-slide, let go of Crouch and press it again within 0.29 s. The slide speeds up to 2.6 times your running speed and holds that speed for 0.3 s again.
- Chain them in an even rhythm: run, then Crouch, Crouch, Crouch. Between presses the slide keeps its speed and the kick stays out.
- The movement keys you hold aim the dash, as they aim PB's dash; with none held it follows the slide.
- A tap just after the slide runs out brings it back.
- In bullet time the timing stretches with the slowdown.
- The tap reads the Crouch key (`+crouch`); the crouch toggle never taps.

| Slide (measured, 2026-12-18) | Length | Distance |
|---|---|---|
| PB's own | 0.37 s | 365 units |
| Two Dash Slides | 1.06 s | 1269 units |

## Dash Roll

- With First Person Rolling, press Roll again mid-roll. One charge speeds the roll up and runs it straight into another roll.
- One Dash Roll a roll, and 3 rolls a chain at most: after the third you stand up, and can roll again right after.
- A Dash Punch's or dash strike's hit rumbles a gamepad on UZDoom 5; a Dash Slide and a Dash Roll rumble as PB's dash does.

## Dash Punch and dash strikes

- A punch with either hand up to 0.4 s after PB's dash starts is a Dash Punch: it hits as hard as PB's dropkick, berserk included, as a kick in PB's 0.2 s dash window is PB's dropkick.
- The fist stays out at full reach for 0.14 s longer and swells toward you, then pulls back. Any of PB's punches do this: jab, hook, uppercut or backhand.
- A kick or punch out of a Dash Roll, or one pressed up to 0.2 s after it ends, hits as hard as a dropkick too, and a punch holds its reach the same way. A kick out of a Dash Roll is PB's dropkick itself. Out of the roll, First Person Rolling's 75% strike bonus comes on top, so a kick and a punch out of a Dash Roll deal the same.

## Settings

Options > Dash. With the PDA, the same rows are in SETTINGS.

| Setting | Default | Effect |
|---|---|---|
| Dash Slide | On | Off: PB's slide |
| Dash Roll | On | Off: Roll pressed mid-roll does nothing |
| Dash Strikes | On | Off: punches and kicks after a dash or a Dash Roll hit as usual |

## Changes to Project Brutality

- With a charge ready, letting go of Crouch holds the slide at its speed for 0.29 s, the time a tap has, then you stand. With the meter empty, letting go ends the slide at once, except during a dash's 0.3 s.
- After a Dash Slide the slide kick holds its leg out until the slide ends.

## Integrations

- PDA: a SKILLS page, DASH, with a clip.
- First Person Rolling: Dash Roll, and dash strikes out of a roll.
- Josh's Arcade Doom: DASH SLIDE! (a kill within 2 s of a Dash Slide, in place of the slide's own SLIDE KILL), DOUBLE DASH SLIDE! (after a slide's second), DASH ROLL!, DOUBLE DASH ROLL! and DASH PUNCH!.
- Bullet Time X: the timing stretches with the slowdown.
