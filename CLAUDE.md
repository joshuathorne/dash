# Slide Dash maintainer instructions

Scope: `Addons/CUSTOM/slide_dash`, shipped as `Addons/GAMEPLAY/slide_dash.pk3`. Player docs: `README.md`.

The shared rules (gates, compile loop, prohibitions, working principles) are in `../pda/CLAUDE.md`; follow them here.

## Owner's calls (2026-12-18)

- The goal: "right now there is no way to extend a slide, since the slide happens at run speed. Can we integrate dashes into slides, so you can boost and continue slides?"
- The trigger is a crouch tap, never the Dash key: "this won't work if you have to press dash while sliding, the timing is too tight. We need to make a system where you can quickly release and re-press crouch to trigger the dash and prolong the slide." The window is short: "It can be a very brief window" (`slide_dash_tap` 6 tics).
- Cost: PB's dash meter, as a dash spends it. Direction: the movement keys, as PB aims a dash. Scoring: Arcade Doom's own SLIDE DASH. Each picked from offered options.

## Dependencies

Project Brutality at compile time: `SlideDash_Handler` casts the pawn to `PlayerPawnBase` and reads and writes its public slide and dash fields (`CanCSlide`, `CSlideStartTime`, `MaximumSlideSpeed`, `MaxGroundSpeed`, `dashCharge`, `waiting`, constants `CSLIDE_DURATION`, `DASH_MAX_CHARGE`). The archive fails to load without PB. PB's inventory names (`CanSlideKick`, `PB_PowerSpeed`) go through `Name` variables.

## Files

| Path | Contents |
|---|---|
| `zscript/slide_dash/dash.zs` | `SlideDash_Handler`: the crouch hold, the tap, the dash, the revive, the `slidedash.dash` notice |
| `zscript/slide_dash/guide.zs` | `SlideDash_Guide`: the SKILLS page, its moves as MOVE rows (`pda_themes/docs/skills.md`) |
| `cvarinfo.txt` | `slide_dash_enabled` (user, menu), the design constants `slide_dash_tap`, `slide_dash_speed`, `slide_dash_hold`, the readout `slide_dash_debug` |
| `MENUDEF.txt`, `LANGUAGE.txt` | Options > Slide Dash, one row; its help is `SLIDEDASH_ENABLED_TIP` |

## Mechanism

PB runs the slide inside its PlayerThink (`PlayerPawn.zc` MovePlayer: `CSlideInitiator`, then `CSlideMove`) and ends it the tic `CrouchMove` records a stand (`player.crouchdir == 1`, `PlayerPawn.zc:1238`). `WorldTick` runs after every PlayerThink and before thinkers move (VkDoom `p_tick.cpp:166-173`).

- **The hold.** While a slide runs with Crouch held, `WorldTick` sets `player.crouching = -1`. PB's `CheckCrouch` reads `crouching` before the button (`PlayerPawn.zc:1069-1076`), so on the tic Crouch is let go the crouch still holds and the slide goes on; while the button is down `CheckCrouch` zeroes it each tic. After a let-go the hold lasts `slide_dash_tap` tics, then gives the crouch back (`Hold`), and PB ends the slide as the player stands. Only a hold this handler set is given back, so a crouch toggle stays. A crouch-toggle slide never arms the hold.
- **The tap.** Crouch pressed again within `slide_dash_tap` of the let-go dashes (`Tap`) while PB's own dash test passes (`!waiting`, `dashCharge >= DASH_MAX_CHARGE / 2`, `PlayerPawn.zc:1737`) and `Blocked` finds no wall or body within 100 along the dash (`CSlideMove`'s stop test). The dash sets `MaximumSlideSpeed` and `Vel` to `slide_dash_speed` times the running speed, aimed by the movement keys as PB aims a dash (`PlayerPawn.zc:1745`; the slide's own heading with none held), and `CSlideStartTime` so PB's full-speed stretch runs `slide_dash_hold` tics again. It spends the meter as PB's dash does (`Spend`, `PlayerPawn.zc:1749-1756`) and plays PB's dash sound, screen effect (`PB_DashWhatchamacallit`) and shake.
- **The revive.** A slide that ran out under the hold (`endedAt`) comes back on a tap within `slide_dash_tap`, on the ground: `CanCSlide`, `CanSlideKick` and PB's slide start sound, as `CSlideInitiator` starts one. PB halves `MaxGroundSpeed` for a crouched walk outside a slide (`DoomHandleMove`, `PlayerPawn.zc:861`), so the revive's speed comes from the running speed the slide had (`run`).
- PB's Dash key plays no part: a slide kick holds `IsSlideKicking`, which blocks PB's dash for nearly every slide (`PlayerPawn.zc:1737`).

## Coexistence

- Meteor Smash's ledge trigger ends the slide (`EndSlide`) in the air; a revive needs the ground, so a smash never comes back as a slide.
- Arcade Doom's `CSH_Game.Sliding` reads `CanCSlide` and `IsSlideKicking`; an extended slide stays one slide to its slide kill, slide dodge and SLIDE METEOR.
- Parry: the slide kick's tokens open parry swings as before; a revived slide gives `CanSlideKick`, so it kicks again.

## Service notice

Every Service whose class name holds "SlideDash" hears `GetInt("slidedash.dash", kind, count, speed, pawn)` on each dash: kind `dash` or `revive`, the dash's count this slide, its speed in map units a tic, the player's pawn. Arcade Doom's `CSH_SlideDashListener` (`joshs_arcade_doom/csh_classes/partners.txt`) arms SLIDE DASH from it; keep the request and arguments stable, or change both sides.

## Compile

The standalone compile fails without PB. Compile in the player's profile with this source appended:

```bash
bash E:/tmp/zdl_compile.sh "roms/Project Brutality.zdl" E:/tmp/<name>.log Addons/CUSTOM/slide_dash
```

Baseline: 9 script errors from other archives.

## Tests

`E:/tmp/slidedash/run.ps1 -Tag NAME -Keys "<console inputs with waits>" [-Set "+set ..."] [-Monsters] [-Extra @(<source dirs>)]` runs the player's profile minus CorruptionCards, mk-champions and War Trophies, plus this source, Meteor Smash's arena (`E:/tmp/meteor/arena`) and the probe `E:/tmp/slidedash/probe`, which puts the player in the arena's corner and logs each tic of the slide (`SDP`), then `SDP RESULT` (slide tics, distance, final crouch). `sdp_kill N` kills a monster N tics after the first dash (`sdp_kill_plain 1`: after the slide starts).

Measured 2026-12-18 (inputs: `wait 70; +speed; +forward; wait 8; +crouch; ...`):

| Trial | Slide | Distance |
|---|---|---|
| No tap | 13 tics | 365 |
| Two taps, the second a revive | 37 tics | 1269 |
| Three taps 8 tics apart | 29 tics, the third refused for charge | 1023 |
| Two taps, Slide Dash off | 8 tics (the let-go ends it) | 223 |
| A tap 10 tics after the let-go | 13 tics, no dash | 365 |
| Let go, no tap | 13 tics (Slide Dash off: 6) | 365 (162) |

Every trial ends standing (`crouchfactor` 1, `crouching` 0). With Arcade Doom's source: a kill 6 tics after a dash prints `csh slide: kill 6 tics after a slide dash` (SLIDE DASH); after a plain slide, the slide's own kill.

## Packing

```bash
cd E:/M.Doom
python Addons/CUSTOM/slide_dash/tools/pack.py Addons/CUSTOM/slide_dash Addons/GAMEPLAY/slide_dash.pk3
```

The player's game holds the pk3 open while it runs: install with `E:/tmp/install_on_exit.ps1`.
