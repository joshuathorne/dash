// SlideDash_Handler: a crouch tap mid-slide is a dash that speeds Project Brutality's crouch slide up and starts its
// full-speed stretch again. PB runs the slide in its PlayerThink (PlayerPawn.zc MovePlayer: CSlideInitiator, then
// CSlideMove) and ends it the tic CrouchMove records a stand (crouchdir 1, PlayerPawn.zc:1238). WorldTick runs after
// every PlayerThink and before the thinkers move (VkDoom p_tick.cpp:166-173), so it sees this tic's slide, and a Vel
// written here moves the player this tic. Button edges are real here: G_Ticker writes oldbuttons before it copies
// the new command (g_game.cpp:1278).
class SlideDash_Handler : EventHandler
{
	// Per player: the tic Crouch was let go while the hold was armed (0 for none), whether this handler holds the
	// crouch, last tic's slide, the tic the slide ended under the hold (0 for none), the dashes this slide, and the
	// running speed the slide had. PB sets MaxGroundSpeed to the running speed each tic (PlayerPawn.zc:202) and halves
	// it for a crouched walk outside a slide (DoomHandleMove, :861), so a slide brought back reads the remembered one.
	int letGo[MAXPLAYERS];
	bool holding[MAXPLAYERS];
	bool slid[MAXPLAYERS];
	int endedAt[MAXPLAYERS];
	int dashes[MAXPLAYERS];
	double run[MAXPLAYERS];

	// Per player: whether a slide dash spent PB's dash meter last, which turns the meter green, and the charge this
	// handler saw last tic.
	bool green[MAXPLAYERS];
	int charge[MAXPLAYERS];

	// PB's tokens, named through variables: a literal converts at compile time (actor.zs:921).
	const KICK_TOKEN = "CanSlideKick";
	const FREE_DASH = "PB_PowerSpeed";

	// The meter's green: a multiply on PB's own cyan chevrons (0, 163, 215 at the brightest), which leaves their
	// green channel and their shading. Opaque, as DTA_Color multiplies alpha too (v_2ddrawer.cpp:381).
	const GAUGE_GREEN = 0xff00ff00;

	// PB's dash feedback (PlayerPawn.zc:1761-1773): the dash sound on its channel, the screen effect PBHandler
	// draws for the interface event, and the camera shake for a dash's 10 tics.
	const DASH_CHANNEL = 69;
	const DASH_SHAKE_TICS = 10;

	// The slide's own start sound and channel (PlayerPawn.zc:1173), for a slide the dash brings back.
	const SLIDE_CHANNEL = 32;

	// CSlideMove's look ahead (PlayerPawn.zc:1231-1238): a wall or a body this close ends the slide.
	const AHEAD = 100.0;

	// PB's slide kick: the layer its kick runs on (A_LegOverlay(-999, "DoKick"), BaseWeapon.zc:592), and the swing
	// its leg holds forward, SLDK GHIJKLMNMLKJ before LowerKick (BaseWeapon_Melee.zsc:298-307). Frame J (9) opens and
	// closes the swing, so the leg goes from the last J back to the first with no visible step.
	const KICK_LAYER = -999;
	const KICK_SPRITE = "SLDK";
	const SWING_FRAME = 9;

	// The longest slowdown the windows stretch by: Bullet Time X's dodge slows the player 14 times (its cvarinfo).
	const MAX_SLOW = 16.0;

	override void WorldTick()
	{
		for(int n = 0; n < MAXPLAYERS; n++)
		{
			if(!playeringame[n]) continue;

			Watch(n);
			Think(n);
		}
	}

	// A drop in the charge between two of this handler's tics is PB's own spend: its dash (PlayerPawn.zc:1749-1756)
	// or its dash jump (:705-713). PB's Tick runs after WorldTick, and its refill only raises the charge (:1812-1817).
	// PB's spend turns the meter back to PB's cyan; a slide dash (Tap) turns it green.
	private void Watch(int n)
	{
		let pb = PlayerPawnBase(players[n].mo);
		int now = pb ? pb.dashCharge : 0;

		if(now < charge[n]) green[n] = false;

		charge[n] = now;
	}

	private void Think(int n)
	{
		PlayerInfo p = players[n];
		let pb = PlayerPawnBase(p.mo);

		if(!pb || pb.health <= 0 || !On(p))
		{
			Hold(n, false);
			letGo[n] = 0;
			endedAt[n] = 0;
			slid[n] = false;
			return;
		}

		int now = level.maptime;
		int tap = Ticks(slide_dash_tap, pb);
		bool down = (p.cmd.buttons & BT_CROUCH) != 0;
		bool was = (p.oldbuttons & BT_CROUCH) != 0;
		bool sliding = pb.CanCSlide;

		if(sliding && !slid[n]) dashes[n] = 0;
		if(sliding) run[n] = pb.MaxGroundSpeed;
		if(slid[n] && !sliding && holding[n]) endedAt[n] = now;
		slid[n] = sliding;

		if(down)
		{
			if(!was && letGo[n] > 0 && now - letGo[n] <= tap) Tap(n, pb, now, tap);

			letGo[n] = 0;

			// Armed while the slide runs and a dash is affordable or a dash's full-speed stretch runs: PB's
			// CheckCrouch reads crouching before the button (PlayerPawn.zc:1069-1076), so on the tic Crouch is let go
			// the crouch still holds and CSlideMove keeps the slide. While the button is down CheckCrouch zeroes it
			// each tic, so this only matters on the release. Otherwise letting go ends the slide as in PB.
			Hold(n, pb.CanCSlide && (Affordable(pb) || Boosting(n, pb, now)));
			Leg(n, pb);
			return;
		}

		if(was && holding[n]) letGo[n] = now;

		// After a let-go the slide holds while a tap can still come, and while a dash's stretch runs, so a tapped
		// last dash plays out in full.
		bool pending = letGo[n] > 0 && now - letGo[n] < tap && Affordable(pb);
		bool keep = letGo[n] > 0 && (pending || Boosting(n, pb, now));

		Hold(n, keep);

		// While a tap can still come the slide keeps its speed: PB's friction starts CSLIDE_DURATION after
		// CSlideStartTime (CSlideMove, PlayerPawn.zc:1201-1205), and CSlideMove runs before the next WorldTick.
		if(pending && pb.CanCSlide)
			pb.CSlideStartTime = max(pb.CSlideStartTime, now + 1 - PlayerPawnBase.CSLIDE_DURATION);

		if(!keep)
		{
			letGo[n] = 0;
			endedAt[n] = 0;
		}

		Leg(n, pb);
	}

	// PB's own dash test (PlayerPawn.zc:1737): half the meter and no refill under way.
	private bool Affordable(PlayerPawnBase pb)
	{
		return !pb.waiting && pb.dashCharge >= PlayerPawnBase.DASH_MAX_CHARGE / 2;
	}

	// A dash's full-speed stretch: Tap moves CSlideStartTime so PB's friction waits slide_dash_hold tics.
	private bool Boosting(int n, PlayerPawnBase pb, int now)
	{
		return dashes[n] > 0 && pb.CanCSlide && now < pb.CSlideStartTime + PlayerPawnBase.CSLIDE_DURATION;
	}

	// A window of `base` tics in the player's time. Bullet Time X divides the player's Speed by its movement
	// multiplier while it runs (BulletTime.zs:1098, :1178), and PB's slide speeds follow Speed (MaxGroundSpeed,
	// PlayerPawn.zc:198-201) while its slide clock and level.maptime run on, so a slowed player gets the windows
	// stretched by the same factor.
	private int Ticks(int base, PlayerPawn pb)
	{
		double normal = pb.Default.Speed;
		double slow = pb.Speed > 0 && normal > pb.Speed ? min(normal / pb.Speed, MAX_SLOW) : 1.0;

		return int(base * slow + 0.5);
	}

	// PB's slide kick keeps its leg forward while a tap can still come, after a dash or during a let-go: when the
	// animation reaches the swing's last frame, it goes back to the swing's first. PB's own exits stay: the kick
	// hitting something or the player standing lowers the leg (BaseWeapon_Melee.zsc:298-307).
	private void Leg(int n, PlayerPawnBase pb)
	{
		if(dashes[n] == 0 && letGo[n] == 0) return;
		if(!pb.CanCSlide && endedAt[n] == 0) return;

		PSprite psp = pb.player.FindPSprite(KICK_LAYER);

		if(!psp || !psp.CurState || !psp.Caller) return;

		State lower = psp.Caller.FindStateByString("LowerKick", true);

		if(!lower || psp.CurState.NextState != lower) return;

		State swing = Swing(psp.Caller);

		if(!swing || swing == psp.CurState) return;

		psp.SetState(swing);
		Note(n, "slide kick leg held forward");
	}

	// The swing's first frame: the first SLDK J after the weapon's SlideKick label.
	private State Swing(Actor weapon)
	{
		Name sprite = KICK_SPRITE;
		int index = Actor.GetSpriteIndex(sprite);
		State st = weapon.FindStateByString("SlideKick", true);

		for(int i = 0; st && i < 32; i++, st = st.NextState)
		{
			if(st.sprite == index && st.Frame == SWING_FRAME) return st;
		}

		return null;
	}

	// Crouch pressed again within the tap: dash the slide, or bring back one that ran out under the hold.
	private void Tap(int n, PlayerPawnBase pb, int now, int tap)
	{
		bool live = pb.CanCSlide;
		bool back = !live && endedAt[n] > 0 && now - endedAt[n] <= tap && pb.player.onground;

		if(!live && !back)
		{
			Note(n, "tap after the slide ended");
			return;
		}

		if(!Affordable(pb))
		{
			Note(n, String.Format("no dash charge (%d of %d%s)", pb.dashCharge, PlayerPawnBase.DASH_MAX_CHARGE,
								  pb.waiting ? ", refilling" : ""));
			return;
		}

		Vector2 dir = Heading(pb);

		if(Blocked(pb, dir))
		{
			Note(n, "a wall or a body ahead");
			return;
		}

		Spend(pb);
		green[n] = true;
		charge[n] = pb.dashCharge;

		double base = live ? pb.MaxGroundSpeed : run[n];
		double speed = max(pb.MaximumSlideSpeed, slide_dash_speed * base);

		if(back)
		{
			Name kick = KICK_TOKEN;

			pb.CanCSlide = true;
			pb.A_GiveInventory(kick);
			pb.A_StartSound("SlideKick/Start", SLIDE_CHANNEL);
		}

		pb.MaximumSlideSpeed = speed;
		pb.CSlideStartTime = now + Ticks(slide_dash_hold, pb) - PlayerPawnBase.CSLIDE_DURATION;
		pb.Vel.XY = speed * dir;
		endedAt[n] = 0;
		slid[n] = true;
		dashes[n]++;

		pb.A_StartSound("player/dash", DASH_CHANNEL, CHANF_OVERLAP);
		EventHandler.SendInterfaceEvent(n, "PB_DashWhatchamacallit");
		pb.A_QuakeEx(2, 2, 2, DASH_SHAKE_TICS, 0, 1, "", QF_SCALEDOWN, rollintensity: 0.2);

		Note(n, String.Format("%s %d: speed %.1f (%.2fx run), charge %d, tap window %d", back ? "revive" : "dash",
							  dashes[n], speed, speed / max(1.0, base), pb.dashCharge, tap));

		Announce(pb, back ? "revive" : "dash", dashes[n], speed);
	}

	// The movement keys' direction, as PB aims a dash (PlayerPawn.zc:1745); with none held, the slide's own.
	private Vector2 Heading(PlayerPawnBase pb)
	{
		UserCmd cmd = pb.player.cmd;

		if(cmd.forwardmove || cmd.sidemove)
			return Actor.AngleToVector(pb.angle - atan2(cmd.sidemove, cmd.forwardmove));

		return pb.Vel.XY.Length() > 0.01 ? pb.Vel.XY.Unit() : Actor.AngleToVector(pb.angle);
	}

	// CSlideMove's stop test along the dash's direction, at the head and at the feet, so no charge is spent on a dash
	// the slide's next tic would end.
	private bool Blocked(PlayerPawnBase pb, Vector2 dir)
	{
		double ang = atan2(dir.y, dir.x);
		FLineTraceData head, feet;

		pb.LineTrace(ang, AHEAD, 0, TRF_SOLIDACTORS | TRF_BLOCKSELF, pb.Height, data: head);
		pb.LineTrace(ang, AHEAD, 0, TRF_SOLIDACTORS | TRF_BLOCKSELF, 0, data: feet);

		return head.Distance < AHEAD || (feet.Distance < AHEAD && feet.HitType == TRACE_HitActor);
	}

	// A dash's cost on PB's meter (PlayerPawn.zc:1749-1756): half of it, all of it from a part-filled meter, which
	// then refills before the next; nothing with PB's speed powerup.
	private void Spend(PlayerPawnBase pb)
	{
		if(pb.dashCharge < PlayerPawnBase.DASH_MAX_CHARGE)
		{
			pb.waiting = true;
			pb.dashCharge = 0;
		}

		Name free = FREE_DASH;

		if(!pb.FindInventory(free))
			pb.dashCharge = max(0, pb.dashCharge - PlayerPawnBase.DASH_MAX_CHARGE / 2);
	}

	// Holds or gives back the player's crouch. Gives back only the hold this handler set, so a crouch toggle stays.
	private void Hold(int n, bool on)
	{
		if(on)
		{
			players[n].crouching = -1;
			holding[n] = true;
			return;
		}

		if(holding[n] && players[n].crouching == -1) players[n].crouching = 0;

		holding[n] = false;
	}

	private bool On(PlayerInfo p)
	{
		let cv = CVar.GetCVar('slide_dash_enabled', p);
		return cv && cv.GetBool();
	}

	// Every Service whose class name holds "SlideDash" hears each dash: GetInt("slidedash.dash", "dash" or "revive",
	// the dash's count this slide, its speed, the player's pawn).
	private void Announce(Actor pawn, String kind, int count, double speed)
	{
		let it = ServiceIterator.Find("SlideDash");
		Service s;

		while((s = it.Next())) s.GetInt("slidedash.dash", kind, count, speed, pawn);
	}

	private void Note(int n, String what)
	{
		if(slide_dash_debug) Console.Printf("slide_dash p%d tic %d: %s", n, level.maptime, what);
	}

	// PB's dash meter in green while a slide dash spent it last. PB_Hud_ZS draws the meter's two chevrons in
	// DrawFullScreenStuff (PB_Hud.zs:1262-1273). RenderOverlay runs right after the status bar's Draw (UZDoom
	// d_main.cpp:1446-1447, shared_sbar.cpp:1219) with PB's sway still set, so the same two calls, on PB's own
	// textures under a green multiply, land on PB's chevrons. Their alpha is 1-bit, so the green covers the cyan at
	// every fade step. The positions, the scale pulse and the thresholds are PB's.
	override void RenderOverlay(RenderEvent e)
	{
		let hud = PB_Hud_ZS(StatusBar);

		if(!hud || !hud.Dasher) return;

		int n = hud.Dasher.PlayerNumber();

		if(n < 0 || n >= MAXPLAYERS || !green[n]) return;

		// PB's gates on its fullscreen HUD (PB_Hud.zs:248, DrawVisorStuff's dead visor at :1187-1210) and on the
		// meter: its speed powerup draws gold chevrons (:1262-1265).
		if(hud.hudState == BaseStatusBar.HUD_None || !(hud.screenblocks < 11 || (hud.screenblocks < 12 && !hud.altHUDEnabled))) return;
		if(hud.diedTic > 0 && level.MapTime >= hud.diedTic + 17) return;

		Name free = FREE_DASH;

		if(hud.Dasher.FindInventory(free)) return;

		double alpha = clamp(hud.dashIndAlpha, 0.0, 1.0);

		if(alpha <= 0) return;

		int left = hud.Dasher.dashCharge;
		int flags = StatusBarCore.DI_SCREEN_LEFT_BOTTOM | StatusBarCore.DI_ITEM_VCENTER;

		// After Draw the engine puts the bar back in status bar space (BeginStatusBar, shared_sbar.cpp:1100); PB
		// draws in HUD space (BeginHUD, PB_Hud.zs:247). Draw there, then give the engine's space back.
		hud.BeginHUD();
		hud.PBHud_DrawImage(left >= 17.5 ? "DASHHUD2" : "DASHHUD1", (241 - 9 * hud.dashScale2, -60),
							flags | StatusBarCore.DI_ITEM_LEFT, alpha, scale: (1 + hud.dashScale1, 1 + hud.dashScale1),
							col: GAUGE_GREEN);
		hud.PBHud_DrawImage(left >= 35 ? "DASHHUD2" : "DASHHUD1", (265 + 9 * hud.dashScale1, -60),
							flags | StatusBarCore.DI_ITEM_RIGHT, alpha, scale: (1 + hud.dashScale2, 1 + hud.dashScale2),
							col: GAUGE_GREEN);
		hud.BeginStatusBar();
	}
}
