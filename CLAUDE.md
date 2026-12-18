# Slide Dash maintainer instructions

Scope: `Addons/CUSTOM/slide_dash`, shipped as `Addons/GAMEPLAY/slide_dash.pk3`. Player docs: `README.md`.

The shared rules (gates, compile loop, prohibitions, working principles) are in `../pda/CLAUDE.md`; follow them here.

## Owner's calls (2026-12-18)

- The goal: "right now there is no way to extend a slide, since the slide happens at run speed. Can we integrate dashes into slides, so you can boost and continue slides?"
- The trigger is a crouch tap, never the Dash key: "this won't work if you have to press dash while sliding, the timing is too tight. We need to make a system where you can quickly release and re-press crouch to trigger the dash and prolong the slide." The window was first "a very brief window" (6 tics), then sized to the owner's rhythm: "In even beats 1, 2, 3. run -> crouch, crouch, crouch" (`slide_dash_tap` 10 tics).
- The chain is one smooth slide: "the leg begins to curl back before you can get in the second queue ... Can we have the leg remain forward longer in case of a second boost prompt"; "at the moment of boost, smooth it a bit so it can be more smoothly chained. Right now it's like he keeps trying to get up"; "When I play in slow motion, there's really no way to get the timings in so it remains a smooth uninterupted slide".
- Cost: PB's dash meter, as a dash spends it. Direction: the movement keys, as PB aims a dash. Scoring: Arcade Doom's own SLIDE DASH. Each picked from offered options.
- Feedback: "the slide dash should get the same dash screen effect the dash does"; "slide dashes should use the same dash-gauge as regular dashes"; "Ensure boost slide is able to consume the double boost" (both of the meter's charges, two dashes in one slide); "if we trigger it with a slide, the dash gauge becomes pb green".
- The green is PB's own chevrons tinted live, never copied art: "If we draw over we should be grabbing their element, coloring and using it live, we can't copy it." PB ships no license.

## Dependencies

Project Brutality at compile time: `SlideDash_Handler` casts the pawn to `PlayerPawnBase` and reads and writes its public slide and dash fields (`CanCSlide`, `CSlideStartTime`, `MaximumSlideSpeed`, `MaxGroundSpeed`, `dashCharge`, `waiting`, constants `CSLIDE_DURATION`, `DASH_MAX_CHARGE`). The archive fails to load without PB. PB's inventory names (`CanSlideKick`, `PB_PowerSpeed`) go through `Name` variables.

The green meter reads PB's status bar, `PB_Hud_ZS`: fields `Dasher`, `dashIndAlpha`, `dashScale1`, `dashScale2`, `hudState`, `screenblocks`, `altHUDEnabled`, `diedTic`, and calls its `PBHud_DrawImage` on its textures `DASHHUD1` and `DASHHUD2`. It copies the meter's two draw calls (`PB_Hud.zs:1262-1273`: positions, scale pulse, the 17.5 and 35 thresholds); a PB release that moves the meter needs them copied again. Under any other status bar the meter stays PB's.

The leg reads PB's slide kick: layer -999 (`A_LegOverlay(-999, "DoKick")`, `BaseWeapon.zc:592`), the weapon's labels `SlideKick` and `LowerKick` and sprite `SLDK` frame J (`BaseWeapon_Melee.zsc:280-307`). A weapon whose kick lacks them keeps PB's animation.

Slow motion reads the player's `Speed` against the class default: Bullet Time X divides `Speed` by its movement multiplier while it runs (`BulletTime.zs:1098`, `:1178`). No compile-time tie to BTX.

## Files

| Path | Contents |
|---|---|
| `zscript/slide_dash/dash.zs` | `SlideDash_Handler`: the crouch hold, the tap, the dash, the revive, the leg (`Leg`, `Swing`), the slow-motion windows (`Ticks`), the `slidedash.dash` notice, the green meter (`Watch`, `RenderOverlay`) |
| `zscript/slide_dash/guide.zs` | `SlideDash_Guide`: the SKILLS page in Meteor Smash's shape (`MEDIA;LEFT`, the rule, Slide, Slide dash and Double dash as MOVE rows in the owner's rhythm, the meter's two charges and the tap window read from `slide_dash_tap`, Bullet Time X's line while it is loaded, the clip) |
| `clips/slide_dash.ivf` | The SKILLS clip: run, then Crouch, Crouch, Crouch in the test arena, demo loadout. Encoded by `tools/make_clips.py` from `Captures/slide_dash/chain.mkv`, filmed by `E:/tmp/slidedash/clip.ps1` |
| `cvarinfo.txt` | `slide_dash_enabled` (user, menu), the design constants `slide_dash_tap`, `slide_dash_speed`, `slide_dash_hold`, the readout `slide_dash_debug` |
| `MENUDEF.txt`, `LANGUAGE.txt` | Options > Slide Dash, one row; its help is `SLIDEDASH_ENABLED_TIP` |

## Mechanism

PB runs the slide inside its PlayerThink (`PlayerPawn.zc` MovePlayer: `CSlideInitiator`, then `CSlideMove`) and ends it the tic `CrouchMove` records a stand (`player.crouchdir == 1`, `PlayerPawn.zc:1238`). `WorldTick` runs after every PlayerThink and before thinkers move (VkDoom `p_tick.cpp:166-173`).

- **The hold.** While a slide runs with Crouch held and a dash is affordable (`Affordable`, PB's own dash test: `!waiting`, `dashCharge >= DASH_MAX_CHARGE / 2`, `PlayerPawn.zc:1737`) or a dash's full-speed stretch runs (`Boosting`), `WorldTick` sets `player.crouching = -1`. PB's `CheckCrouch` reads `crouching` before the button (`PlayerPawn.zc:1069-1076`), so on the tic Crouch is let go the crouch still holds and the slide goes on; while the button is down `CheckCrouch` zeroes it each tic. After a let-go the hold lasts while a tap can still come (`slide_dash_tap` tics, a dash affordable) or the dash's stretch runs, so a tapped last dash plays out; then it gives the crouch back (`Hold`) and PB ends the slide as the player stands. With the meter short and no stretch running, a let-go ends the slide as in PB. Only a hold this handler set is given back, so a crouch toggle stays. A crouch-toggle slide never arms the hold.
- **The speed hold.** While a tap can still come, `CSlideStartTime` follows the tic so PB's friction (`CSlideMove`, `PlayerPawn.zc:1201-1205`) waits: the slide keeps its speed through the gap between taps, with no sag before the next dash.
- **The tap.** Crouch pressed again within `slide_dash_tap` of the let-go dashes (`Tap`) while the dash is affordable and `Blocked` finds no wall or body within 100 along the dash (`CSlideMove`'s stop test). The dash sets `MaximumSlideSpeed` and `Vel` to `slide_dash_speed` times the running speed, aimed by the movement keys as PB aims a dash (`PlayerPawn.zc:1745`; the slide's own heading with none held), and `CSlideStartTime` so PB's full-speed stretch runs `slide_dash_hold` tics again. It spends the meter as PB's dash does (`Spend`, `PlayerPawn.zc:1749-1756`) and plays PB's dash sound, screen effect (`PB_DashWhatchamacallit`) and shake.
- **The leg.** PB's slide kick swings its leg forward over `SLDK GHIJKLMNMLKJ`, then `LowerKick` curls it back over `OPQRSTU` (`BaseWeapon_Melee.zsc:280-307`), 18 tics after the slide starts. After a dash or during a let-go, while the slide runs or a revive is open, `Leg` sends the animation from the swing's last J back to its first, so the leg stays forward (J to N and back) and the kick goes on hitting. PB's own exits stay: a hit or the player standing lowers the leg. Bullet Time X slows weapon layers -100 to 99 only (`BulletTime.zs:1059-1064`), so at -999 PB's curl ran at full speed under a slowed slide.
- **Slow motion.** `Ticks` stretches `slide_dash_tap` and `slide_dash_hold` by the player's slowdown, `Default.Speed / Speed` (capped at 16). PB's slide speeds follow `Speed` (`MaxGroundSpeed`, `PlayerPawn.zc:198-201`) while `level.maptime` runs on, so under bullet time at 4 the windows are 40 tics and the chain keeps the rhythm of normal time.
- **The revive.** A slide that ran out under the hold (`endedAt`) comes back on a tap within `slide_dash_tap`, on the ground: `CanCSlide`, `CanSlideKick` and PB's slide start sound, as `CSlideInitiator` starts one. PB halves `MaxGroundSpeed` for a crouched walk outside a slide (`DoomHandleMove`, `PlayerPawn.zc:861`), so the revive's speed comes from the running speed the slide had (`run`).
- PB's Dash key plays no part: a slide kick holds `IsSlideKicking`, which blocks PB's dash for nearly every slide (`PlayerPawn.zc:1737`).
- **The green meter.** A slide dash sets `green`; `Watch` clears it when the charge drops between two of the handler's tics, which only PB's own spend does (its dash, `PlayerPawn.zc:1749-1756`, or its dash jump, `:705-713`; the refill only raises it). `RenderOverlay` runs right after PB's status bar draws (UZDoom `d_main.cpp:1446-1447`, `shared_sbar.cpp:1219`), but the engine has put the bar back in status bar space by then (`CallDraw`, `shared_sbar.cpp:1100`), so it enters PB's HUD space with `BeginHUD()`, as PB's `Draw` does (`PB_Hud.zs:247`), repeats the meter's two calls on PB's own textures under a `DTA_Color` multiply of `0xff00ff00` (cyan `0,163,215` comes out `0,163,0`, shading kept), and gives the engine's space back with `BeginStatusBar()`. The chevrons' alpha is 1-bit, so the green covers the cyan at every fade step. It follows PB's gates: the fullscreen HUD's (`PB_Hud.zs:248`), the dead visor's (`diedTic` + 17), and the speed powerup's gold chevrons.

## Coexistence

- Meteor Smash's ledge trigger ends the slide (`EndSlide`) in the air; a revive needs the ground, so a smash never comes back as a slide.
- Arcade Doom's `CSH_Game.Sliding` reads `CanCSlide` and `IsSlideKicking`; an extended slide stays one slide to its slide kill, slide dodge and SLIDE METEOR.
- Parry: the slide kick's tokens open parry swings as before; a revived slide gives `CanSlideKick`, so it kicks again.

## Service notice

Every Service whose class name holds "SlideDash" hears `GetInt("slidedash.dash", kind, count, speed, pawn)` on each dash: kind `dash` or `revive`, the dash's count this slide, its speed in map units a tic, the player's pawn. Arcade Doom's `CSH_SlideDashListener` (`joshs_arcade_doom/csh_classes/partners.txt`) arms SLIDE DASH from it, and DOUBLE DASH when the count is 2 or more; keep the request and arguments stable, or change both sides. Measured 2026-12-18 on the three-beat chain with a kill at a fixed tic (`sdp_kill_at`, the probe reads the arcade's score): after dash 2, +700 (DOUBLE DASH); after dash 1, +450 (SLIDE DASH); after dash 2 with `csh_style_moves` 0, +300 (the slide's own SLIDE KILL).

## Compile

The standalone compile fails without PB. Compile in the player's profile with this source appended:

```bash
bash E:/tmp/zdl_compile.sh "roms/Project Brutality.zdl" E:/tmp/<name>.log Addons/CUSTOM/slide_dash
```

Baseline: 9 script errors from other archives.

## Tests

`E:/tmp/slidedash/run.ps1 -Tag NAME -Keys "<console inputs with waits>" [-Set "+set ..."] [-Monsters] [-Extra @(<source dirs>)]` runs the player's profile minus CorruptionCards, mk-champions and War Trophies, plus this source, Meteor Smash's arena (`E:/tmp/meteor/arena`) and the probe `E:/tmp/slidedash/probe`, which puts the player in the arena's corner and logs each tic of the slide (`SDP`), then `SDP RESULT` (slide tics, distance, final crouch). `sdp_kill N` kills a monster N tics after the first dash (`sdp_kill_plain 1`: after the slide starts), `sdp_kill_at T` at tic T, and the probe then prints the arcade's last gain and score (`SDP arcade`). `sdp_guide 1` prints the arcade STYLE page's slide lines as its SKILLS service answers (`SDP guide`). The PDA page itself: `E:/tmp/d94/skills_gprun.ps1 -Want ("ds" * 28)` on the profile walks SKILLS a row a shot (SLIDE DASH is row 19 of 20 on the owner's stack).

Measured 2026-12-18, `slide_dash_tap` 10 (inputs: `wait 70; +speed; +forward; wait 8; +crouch; ...`; beats are crouch presses of 4 tics):

| Trial | Slide | Distance |
|---|---|---|
| No tap (`r_plain`) | 13 tics | 365 |
| Three beats 12 tics apart (`beat12b`) | 35 tics, 30 then 39 units a tic with no dip, the last dash played out | 1237 |
| Three beats 14 tics apart (`beat14`) | 39 tics | 1376 |
| Let go 6 tics in, no tap (`r_stand`) | 17 tics: the speed holds for the window | 495 |
| A tap 12 tics after the let-go (`r_late`) | 15 tics, no dash | 434 |
| Three beats, Slide Dash off (`r_off`) | 8 tics (the let-go ends it) | 208 |
| Bullet time at 4, beats 42 tics apart (`btx`) | 137 tics, windows 40, leg forward throughout | 1191 |

In every chain the crouch stays down (`cf 0.50`) and the leg loops J to N until the slide ends. The probe also prints PB's overlay alpha each UI tic (`SDO`), the slide, speed, leg frame, crouch, charge, green flag and `Speed` each tic from `sdp_log_from` to `sdp_log_to` (`SDG`), and the meter's gates read off `PB_Hud_ZS` (`SDH`). Bullet time: `netevent bt_activate` in the inputs, `+set bt_adrenaline_unlimited 1`. Screenshots: `-Set "+set screenshot_dir <dir> +set screenshot_type png"` and `screenshot` in the inputs.

Measured 2026-12-18 (`green3`, `back`, `scale`): two slide dashes take the charge 35 to 18 to 0; PB's overlay runs 0.80 to 0 on each, the same steps as PB's own dash; the meter is green after each, through the refill, and back to cyan on the tic PB's dash spends (`SDG 124 green=0 charge=20 dashed=1`). At the player's HUD (`hud_scale 3`, `uiscale 3`, margins -2, sway on) the green covers PB's chevrons with no cyan edge.

Every trial ends standing (`crouchfactor` 1, `crouching` 0). With Arcade Doom's source: a kill 6 tics after a dash prints `csh slide: kill 6 tics after a slide dash` (SLIDE DASH); after a plain slide, the slide's own kill.

## Packing

```bash
cd E:/M.Doom
python Addons/CUSTOM/slide_dash/tools/pack.py Addons/CUSTOM/slide_dash Addons/GAMEPLAY/slide_dash.pk3
```

The player's game holds the pk3 open while it runs: install with `E:/tmp/install_on_exit.ps1`.
