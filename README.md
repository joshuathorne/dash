# Dash

Three moves that spend Project Brutality's dash meter: Dash Slide, Dash Roll and Dash Punch.

## Requirements

- Project Brutality staging (tested: `project_brutality-PB_Staging-11-1-26.pk3`). Load Dash after it.
- UZDoom 5.0.3.
- Dash Roll needs First Person Rolling.

## Meter

- Each move spends one charge of PB's dash meter. A full meter holds two.
- A charge refills in 0.5 s. Spending a charge from a part-filled meter empties it.
- PB's speed powerup makes every move free.

## Dash Slide

- Slide as Project Brutality does: Run + Crouch (`+crouch`), or Kick (`+user4`) + Crouch with PB's BD slide controls on.
- Mid-slide, release Crouch and press it again within 0.29 s. The slide speeds up to 2.6 times running speed for 0.29 s.
- Repeat the press to chain slides.
- Held movement keys aim the dash; with none held it follows the slide.
- A press within 0.29 s after a slide ends restarts it.
- A wall or monster within 100 map units ahead blocks the press and spends no charge.
- The press reads Crouch (`+crouch`); the crouch toggle (`crouch`) is ignored.

## Dash Roll

- Mid-roll, press Roll again. One charge speeds the roll up and runs it into another roll.
- One Dash Roll per roll, 3 rolls per chain. Roll again 0.29 s after a chain ends.

## Dash Punch

- With fists out, punch (`+attack` or `+altattack`) within 0.4 s after Dash (`+user3`). The punch deals PB's dropkick damage, berserk included, and the fist stays out 0.14 s longer.
- A kick or punch out of a Dash Roll, or within 0.2 s after it ends, deals dropkick damage plus First Person Rolling's 75% strike bonus.

## Settings

Options > Dash. With the PDA, the same rows are in SETTINGS.

| Setting | Default | Effect |
|---|---|---|
| Dash Slide | On | Off: PB's slide |
| Dash Roll | On | Off: Roll mid-roll does nothing |
| Dash Strikes | On | Off: punches and kicks after a dash or Dash Roll deal normal damage. Host setting |

## Changes to Project Brutality

- With a charge ready, releasing Crouch holds the slide for 0.29 s, then you stand. With the meter empty, releasing Crouch ends the slide.
- After a Dash Slide the slide kick stays out until the slide ends.

## Integrations

- PDA: DASH SKILLS page.
- First Person Rolling: Dash Roll, dash strikes out of a roll, Dash Buzzsaw.
- Josh's Arcade Doom: DASH SLIDE, DOUBLE DASH SLIDE, DASH ROLL, DOUBLE DASH ROLL, DASH PUNCH.
- Bullet Time X: tap timing stretches with the slowdown.
