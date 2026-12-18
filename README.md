# Slide Dash

Dash out of a Project Brutality slide to keep it going: mid-slide, let go of Crouch and press it again.

## Requirements

- Project Brutality staging (tested: `project_brutality-PB_Staging-11-1-26.pk3`). Load Slide Dash after it.
- UZDoom 5.0.3, the engine Project Brutality staging needs.

## Use

- Slide as Project Brutality does: Crouch while running.
- Mid-slide, let go of Crouch and press it again within 0.17 s. The slide speeds up to 2.6 times your running speed and holds that speed for 0.3 s again.
- The movement keys you hold aim the dash, as they aim PB's dash; with none held it follows the slide.
- Each dash uses a dash's charge from PB's dash meter: two in a row, then the meter refills.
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

- Letting go of Crouch ends a slide 0.17 s later, the time a tap has.

## Integrations

- PDA: SKILLS page.
- Josh's Arcade Doom: a kill within 2 s of a slide dash scores SLIDE DASH, in place of the slide's own SLIDE KILL.
