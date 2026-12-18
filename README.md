# Slide Dash

Dash out of a Project Brutality slide to keep it going: mid-slide, let go of Crouch and press it again.

## Requirements

- Project Brutality staging (tested: `project_brutality-PB_Staging-11-1-26.pk3`). Load Slide Dash after it.
- UZDoom 5.0.3, the engine Project Brutality staging needs.

## Use

- Slide as Project Brutality does: Crouch while running.
- Mid-slide, let go of Crouch and press it again within 0.29 s. The slide speeds up to 2.6 times your running speed and holds that speed for 0.3 s again.
- Chain dashes in an even rhythm: run, then Crouch, Crouch, Crouch. Between presses the slide keeps its speed and the kick stays out.
- The movement keys you hold aim the dash, as they aim PB's dash; with none held it follows the slide.
- Each dash uses one of the two charges on PB's dash meter: two in a row, then the meter refills. After a slide dash the meter shows green; after PB's own dash it shows PB's cyan.
- In bullet time the timing stretches with the slowdown.
- A tap just after the slide runs out brings it back.
- The tap reads the Crouch key (`+crouch`); the crouch toggle never taps.

| Slide (measured, 2026-12-18) | Length | Distance |
|---|---|---|
| PB's own | 0.37 s | 365 units |
| Two dashes | 1.06 s | 1269 units |

## Settings

Options > Slide Dash. With the PDA, the same row is in SETTINGS.

| Setting | Default | Effect |
|---|---|---|
| Slide Dash | On | Off: PB's slide |

## Changes to Project Brutality

- With a dash charge ready, letting go of Crouch holds the slide at its speed for 0.29 s, the time a tap has, then you stand. With the meter empty, letting go ends the slide at once, except during a dash's 0.3 s.
- After a slide dash the slide kick holds its leg out until the slide ends.

## Integrations

- PDA: SKILLS page with a clip.
- Josh's Arcade Doom: a kill within 2 s of a slide dash scores SLIDE DASH, in place of the slide's own SLIDE KILL; after a slide's second dash, DOUBLE DASH.
