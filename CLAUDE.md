# Dash maintainer instructions

Scope: `Addons/CUSTOM/dash`, shipped as `Addons/GAMEPLAY/dash.pk3` (file43 of `roms/Project Brutality.zdl`; also in Auger Zenith and Doom III). Player docs: `README.md`. Was Slide Dash (`Addons/CUSTOM/slide_dash`, `slide_dash.pk3`) until 2026-12-19; this folder is a copy of that git repo (origin still `joshuathorne/slide_dash`).

The shared rules (gates, compile loop, prohibitions, working principles) are in `../pda/CLAUDE.md`; follow them here.

## Owner's calls (2026-12-18, 2026-12-19)

- 2026-12-19, the split: "we add the first person rolling module, and the slide boost module becomes (boost) and boost does boost slide, boost punch and boost roll", then "do the split". Everything that spends PB's dash meter lives here; First Person Rolling keeps the roll, the tackle and strikes out of a roll, and reaches this module only through Services. Renamed cvars, migrated in the player's config (backups `E:/tmp/boost_split_backup`, `E:/tmp/dash_rename_backup`): `slide_dash_enabled` to `boost_slide` to `dash_slide`. The dash roll and dash strikes were First Person Rolling's (`fproll_boost*`); their history and measurements are in its CLAUDE.md.
- Dash punches: "Like boost kicks work, do that with fists. boost punches. punching just after boosting does similar damage to a jump kick", and "a kick out of a boost roll should also do the same damage as the punch out of a roll boost". Measured on `PB_BaronGK` with Arcade Doom: dash punch after a dash 30 + 158 = 188, PB's dropkick 188; kick or punch out of a dash roll 329 each.
- The Dash Punch's look, 2026-12-19, after the owner's play test found no visible effect: "Dash punch should get an elongated strike to emphasize the force of the hit. It should work on the left or right fist." The hold and push are my reading of "elongated"; the 7-tic grace after PB's dash window is mine (a real press after Shift missed PB's 7 tics).
- The name, 2026-12-19: PB names the move "dash" in all player text (key Dash, `PB_DASH_TIP_*`: "dropkick", "dash jump", "charge"), and the owner settled it: "It needs to be a module called dash, and it needs to be called dash, not boost, everywhere, including arcade"; "dash slide, dash punsh, and dash roll are the best way to keep things clean". The module was briefly `boost` the same day.

- The goal: "right now there is no way to extend a slide, since the slide happens at run speed. Can we integrate dashes into slides, so you can boost and continue slides?"
- The trigger is a crouch tap, never the Dash key: "this won't work if you have to press dash while sliding, the timing is too tight. We need to make a system where you can quickly release and re-press crouch to trigger the dash and prolong the slide." The window was first "a very brief window" (6 tics), then sized to the owner's rhythm: "In even beats 1, 2, 3. run -> crouch, crouch, crouch" (`dash_slide_tap` 10 tics).
- The chain is one smooth slide: "the leg begins to curl back before you can get in the second queue ... Can we have the leg remain forward longer in case of a second boost prompt"; "at the moment of boost, smooth it a bit so it can be more smoothly chained. Right now it's like he keeps trying to get up"; "When I play in slow motion, there's really no way to get the timings in so it remains a smooth uninterupted slide".
- Cost: PB's dash meter, as a dash spends it. Direction: the movement keys, as PB aims a dash. Scoring: Arcade Doom's own DASH SLIDE. Each picked from offered options.
- Feedback: "the slide dash should get the same dash screen effect the dash does"; "slide dashes should use the same dash-gauge as regular dashes"; "Ensure boost slide is able to consume the double boost" (both of the meter's charges, two dashes in one slide).
- The meter is PB's own, drawn by PB alone (2026-12-19: "get rid of the green overlay on the dash meter, just use the native meter"). The green tint it replaced was PB's chevrons redrawn under a multiply after a dash slide.

## Dependencies

Project Brutality at compile time: `Dash_Slide` and `Dash_Meter` cast the pawn to `PlayerPawnBase` and reads and writes its public slide and dash fields (`CanCSlide`, `CSlideStartTime`, `MaximumSlideSpeed`, `MaxGroundSpeed`, `dashCharge`, `waiting`, constants `CSLIDE_DURATION`, `DASH_MAX_CHARGE`). The archive fails to load without PB. PB's inventory and class names (`CanSlideKick`, `PB_PowerSpeed`, `PlayerDashed`, `PB_PowerStrength`, `KickAttack`) go through `Name` variables; `KickAttack` is DECORATE, which ZScript cannot name. First Person Rolling: none at compile time; `Dash_Service` answers its requests, and the guide finds it by `FPRoll_Handler`'s name.

The leg reads PB's slide kick: layer -999 (`A_LegOverlay(-999, "DoKick")`, `BaseWeapon.zc:592`), the weapon's labels `SlideKick` and `LowerKick` and sprite `SLDK` frame J (`BaseWeapon_Melee.zsc:280-307`). A weapon whose kick lacks them keeps PB's animation.

Slow motion reads the player's `Speed` against the class default: Bullet Time X divides `Speed` by its movement multiplier while it runs (`BulletTime.zs:1098`, `:1178`). No compile-time tie to BTX.

## Files

| Path | Contents |
|---|---|
| `zscript/dash/slide.zs` | `Dash_Slide`: the crouch hold, the tap, the dash, the revive, the leg (`Leg`, `Swing`), the slow-motion windows (`Ticks`), the `dash.slide` notice |
| `zscript/dash/strike.zs` | `Dash_Meter` (PB's dash test, cost and feedback, shared), `Dash_Player`, `Dash_Strikes` (dash strike presses, windows and top-ups, `Notify`), `Dash_Service` (First Person Rolling's `dash.ask.*` requests, `dash.state`, `dash.topup`) |
| `zscript/dash/guide.zs` | `Dash_Guide`: the DASH SKILLS page: dash slide rows in the owner's rhythm, the dash roll and dash punch rows, numbers read from the cvars, the clip |
| `clips/dash.ivf` | The SKILLS clip (2026-12-19): a double Dash Slide, a Dash Punch and a Dash Roll punch on E-Day EDAY01, demo loadout. Encoded by `tools/make_clips.py` from `Captures/dash/dash.mkv`, filmed by `E:/tmp/demo/rec.ps1` with `E:/tmp/fproll/film/take.cfg` (its `dash` REC) at 1920x1080 from `E:/tmp/fproll/film/film.ini` (the player's config, `vk_hdr` off). Replaced `clips/dash_slide.ivf` |
| `SNDINFO.txt`, `sounds/dash/strike.wav` | `dash/strike` as a dash strike lands outside a roll; generated by `tools/make_sounds.py` |
| `cvarinfo.txt` | Player settings `dash_slide`, `dash_roll` (user), `dash_strike` (server); design constants `dash_slide_tap`, `_speed`, `_hold`, `dash_roll_speed`, `_end`, `dash_damage`, `_berserk`, `dash_grace`, `dash_reach`, `dash_stop`, `dash_punch_hold`, `dash_punch_reach`; the readout `dash_debug` |
| `MENUDEF.txt`, `LANGUAGE.txt` | Options > Dash, three rows; help is `DASH_<ROW>_TIP` |

## Mechanism

PB runs the slide inside its PlayerThink (`PlayerPawn.zc` MovePlayer: `CSlideInitiator`, then `CSlideMove`) and ends it the tic `CrouchMove` records a stand (`player.crouchdir == 1`, `PlayerPawn.zc:1238`). `WorldTick` runs after every PlayerThink and before thinkers move (VkDoom `p_tick.cpp:166-173`).

- **The hold.** While a slide runs with Crouch held and a dash is affordable (`Affordable`, PB's own dash test: `!waiting`, `dashCharge >= DASH_MAX_CHARGE / 2`, `PlayerPawn.zc:1737`) or a dash's full-speed stretch runs (`Dashing`), `WorldTick` sets `player.crouching = -1`. PB's `CheckCrouch` reads `crouching` before the button (`PlayerPawn.zc:1069-1076`), so on the tic Crouch is let go the crouch still holds and the slide goes on; while the button is down `CheckCrouch` zeroes it each tic. After a let-go the hold lasts while a tap can still come (`dash_slide_tap` tics, a dash affordable) or the dash's stretch runs, so a tapped last dash plays out; then it gives the crouch back (`Hold`) and PB ends the slide as the player stands. With the meter short and no stretch running, a let-go ends the slide as in PB. Only a hold this handler set is given back, so a crouch toggle stays. A crouch-toggle slide never arms the hold.
- **The speed hold.** While a tap can still come, `CSlideStartTime` follows the tic so PB's friction (`CSlideMove`, `PlayerPawn.zc:1201-1205`) waits: the slide keeps its speed through the gap between taps, with no sag before the next dash.
- **The tap.** Crouch pressed again within `dash_slide_tap` of the let-go dashes (`Tap`) while the dash is affordable and `Blocked` finds no wall or body within 100 along the dash (`CSlideMove`'s stop test). The dash sets `MaximumSlideSpeed` and `Vel` to `dash_slide_speed` times the running speed, aimed by the movement keys as PB aims a dash (`PlayerPawn.zc:1745`; the slide's own heading with none held), and `CSlideStartTime` so PB's full-speed stretch runs `dash_slide_hold` tics again. It spends the meter as PB's dash does (`Spend`, `PlayerPawn.zc:1749-1756`) and plays PB's dash sound, screen effect (`PB_DashWhatchamacallit`) and shake.
- **The leg.** PB's slide kick swings its leg forward over `SLDK GHIJKLMNMLKJ`, then `LowerKick` curls it back over `OPQRSTU` (`BaseWeapon_Melee.zsc:280-307`), 18 tics after the slide starts. After a dash or during a let-go, while the slide runs or a revive is open, `Leg` sends the animation from the swing's last J back to its first, so the leg stays forward (J to N and back) and the kick goes on hitting. PB's own exits stay: a hit or the player standing lowers the leg. Bullet Time X slows weapon layers -100 to 99 only (`BulletTime.zs:1059-1064`), so at -999 PB's curl ran at full speed under a slowed slide.
- **Slow motion.** `Ticks` stretches `dash_slide_tap` and `dash_slide_hold` by the player's slowdown, `Default.Speed / Speed` (capped at 16). PB's slide speeds follow `Speed` (`MaxGroundSpeed`, `PlayerPawn.zc:198-201`) while `level.maptime` runs on, so under bullet time at 4 the windows are 40 tics and the chain keeps the rhythm of normal time.
- **The revive.** A slide that ran out under the hold (`endedAt`) comes back on a tap within `dash_slide_tap`, on the ground: `CanCSlide`, `CanSlideKick` and PB's slide start sound, as `CSlideInitiator` starts one. PB halves `MaxGroundSpeed` for a crouched walk outside a slide (`DoomHandleMove`, `PlayerPawn.zc:861`), so the revive's speed comes from the running speed the slide had (`run`).
- **Dash roll** (`Dash_Service.Roll`): First Person Rolling asks `dash.ask.roll` on a mid-roll Roll press; with `dash_roll` on and the meter affordable it spends, plays PB's dash feedback and answers 1, and the roll surges to `dash_roll_speed` easing to `dash_roll_end` (`dash.ask.rollspeed`, `dash.ask.rollend` by GetDouble) and runs on into the next roll.
- **Dash strikes** (`Dash_Strikes`): a punch (Fire or AltFire with a melee weapon) while PB's `PlayerDashed` is held, a punch or kick within `dash_grace` of a dash roll's end (`dash.ask.rollend`), or a strike out of a dash roll (`dash.ask.strike`) opens a `dash_reach` window. The window's first fist strike (`WorldThingSpawned`: a `MeleeStrike*` class aimed by a player, not the roundhouse `MeleeStrikeSuperRound`) holds the weapon layer's frame `dash_punch_hold` tics longer (`Grab`): as the strike spawns, the layer already shows the frame it lands in (measured: jab frame C; by the next WorldTick PB has moved to D). While it holds, `Hold` scales the layer up to `dash_punch_reach` about its centre, easing over 2 tics, and gives the scale and pivot back the tic PB moves on; `dash.state` 128 meanwhile, so First Person Rolling's haste leaves the weapon layer alone. A punch counts `dash_grace` tics past PB's `PlayerDashed` (`dashSeen`). Each monster's first hit by a `KickAttack` in it does at least PB's dropkick's damage (`dash_damage`, `dash_damage_berserk`) as `ExtremePunches`, computed in the strike's own damage (`GetMissileDamage`, exact for PB's strikes). For a strike out of a roll, First Person Rolling asks `dash.ask.base` first and adds its 75% on top; this handler then leaves that monster alone. A kick out of a dash roll is PB's DropKick: the roll lends `PlayerDashed` around DoKick's instant frames.
- PB's Dash key plays no part: a slide kick holds `IsSlideKicking`, which blocks PB's dash for nearly every slide (`PlayerPawn.zc:1737`).

## Coexistence

- Meteor Smash's ledge trigger ends the slide (`EndSlide`) in the air; a revive needs the ground, so a smash never comes back as a slide.
- Arcade Doom's `CSH_Game.Sliding` reads `CanCSlide` and `IsSlideKicking`; an extended slide stays one slide to its slide kill, slide dodge and SLIDE METEOR.
- Parry: the slide kick's tokens open parry swings as before; a revived slide gives `CanSlideKick`, so it kicks again.

## Services

Every Service whose class name holds "Dash" hears `GetInt(what, kind, count, speed, pawn)`:

- `dash.slide`: kind `dash` or `revive`, the dash's count this slide, its speed. Replaced Slide Dash's `slidedash.dash`.
- `dash.roll`: the roll's kind, its place in the chain (2 and on), `dash_roll_speed`. Sent as the dash is granted.
- `dash.strike`: `kick`, `melee`, `fire`, `altfire`, `equipment`, `cannon`, `crucible` or `dashpunch`, count 1. Sent at the press (or the launch out of a roll).

`Dash_Service` answers `dash.state` (4 while a dash roll runs, 64 while a dash strike's window is open, 128 while the Dash Punch holds its frame) and `dash.topup` (1 inside this module's own extra `DamageMobj`). Arcade Doom's `CSH_DashListener` (session m-doom-19) scores them; its damage multiplier carries over to a top-up from the hit before it in the same tic. Keep the words and arguments stable, or change both sides.

Measured 2026-12-19 (`E:/tmp/fproll/run_stack.sh`, probe `CRP_DashEar`): dash.roll chain 2 and 3, state 4; dash.strike kick, fire and dashpunch, state 64; dash.slide dash 1 and 2, charge 35 to 18 to 0.

## Compile

The standalone compile fails without PB. Compile in the player's profile with this source appended:

```bash
bash E:/tmp/zdl_compile.sh "roms/Project Brutality.zdl" E:/tmp/<name>.log Addons/CUSTOM/dash
```

Baseline: 9 script errors from other archives.

## Tests

The dash roll and dash strikes run on First Person Rolling's harness: `bash E:/tmp/fproll/run_stack.sh TAG "<input>"` loads both sources in the player's profile (see its CLAUDE.md, Tests). The slide's own harness follows; its probe and runner still name `slide_dash` paths.

`E:/tmp/slidedash/run.ps1 -Tag NAME -Keys "<console inputs with waits>" [-Set "+set ..."] [-Monsters] [-Extra @(<source dirs>)]` runs the player's profile minus CorruptionCards, mk-champions and War Trophies, plus this source, Meteor Smash's arena (`E:/tmp/meteor/arena`) and the probe `E:/tmp/slidedash/probe`, which puts the player in the arena's corner and logs each tic of the slide (`SDP`), then `SDP RESULT` (slide tics, distance, final crouch). `sdp_kill N` kills a monster N tics after the first dash (`sdp_kill_plain 1`: after the slide starts), `sdp_kill_at T` at tic T, and the probe then prints the arcade's last gain and score (`SDP arcade`). `sdp_guide 1` prints the arcade STYLE page's slide lines as its SKILLS service answers (`SDP guide`). The PDA page itself: `E:/tmp/d94/skills_gprun.ps1 -Want ("ds" * 28)` on the profile walks SKILLS a row a shot (DASH SLIDE is row 19 of 20 on the owner's stack).

Measured 2026-12-18, `dash_slide_tap` 10 (inputs: `wait 70; +speed; +forward; wait 8; +crouch; ...`; beats are crouch presses of 4 tics):

| Trial | Slide | Distance |
|---|---|---|
| No tap (`r_plain`) | 13 tics | 365 |
| Three beats 12 tics apart (`beat12b`) | 35 tics, 30 then 39 units a tic with no dip, the last dash played out | 1237 |
| Three beats 14 tics apart (`beat14`) | 39 tics | 1376 |
| Let go 6 tics in, no tap (`r_stand`) | 17 tics: the speed holds for the window | 495 |
| A tap 12 tics after the let-go (`r_late`) | 15 tics, no dash | 434 |
| Three beats, Dash Slide off (`r_off`) | 8 tics (the let-go ends it) | 208 |
| Bullet time at 4, beats 42 tics apart (`btx`) | 137 tics, windows 40, leg forward throughout | 1191 |

In every chain the crouch stays down (`cf 0.50`) and the leg loops J to N until the slide ends. The probe also prints PB's overlay alpha each UI tic (`SDO`), and the slide, speed, leg frame, crouch, charge and `Speed` each tic from `sdp_log_from` to `sdp_log_to` (`SDG`). Bullet time: `netevent bt_activate` in the inputs, `+set bt_adrenaline_unlimited 1`. Screenshots: `-Set "+set screenshot_dir <dir> +set screenshot_type png"` and `screenshot` in the inputs.

Measured 2026-12-18 (`green3`, `back`): two Dash Slides take the charge 35 to 18 to 0; PB's overlay runs 0.80 to 0 on each, the same steps as PB's own dash.

Every trial ends standing (`crouchfactor` 1, `crouching` 0). With Arcade Doom's source: a kill 6 tics after a dash prints `csh slide: kill 6 tics after a dash slide` (DASH SLIDE); after a plain slide, the slide's own kill.

## Packing

```bash
cd E:/M.Doom
python Addons/CUSTOM/dash/tools/pack.py Addons/CUSTOM/dash Addons/GAMEPLAY/dash.pk3
```

The player's game holds the pk3 open while it runs: install with `E:/tmp/install_on_exit.ps1`.
