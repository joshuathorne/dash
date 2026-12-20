// Dash_Slide: a crouch tap mid-slide is a dash that speeds Project Brutality's crouch slide up and starts its
// full-speed stretch again. PB runs the slide in its PlayerThink (PlayerPawn.zc MovePlayer: CSlideInitiator, then
// CSlideMove) and ends it the tic CrouchMove records a stand (crouchdir 1, PlayerPawn.zc:1238). WorldTick runs after
// every PlayerThink and before the thinkers move (VkDoom p_tick.cpp:166-173), so it sees this tic's slide, and a Vel
// written here moves the player this tic. Button edges are real here: G_Ticker writes oldbuttons before it copies
// the new command (g_game.cpp:1278).
class Dash_Slide : EventHandler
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

	// PB's slide token, named through a variable: a literal converts at compile time (actor.zs:921).
	const KICK_TOKEN = "CanSlideKick";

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

			Think(n);
		}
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
		int tap = Ticks(dash_slide_tap, pb);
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
			Hold(n, pb.CanCSlide && (Dash_Meter.Affordable(pb) || Dashing(n, pb, now)));
			Leg(n, pb);
			return;
		}

		if(was && holding[n]) letGo[n] = now;

		// After a let-go the slide holds while a tap can still come, and while a dash's stretch runs, so a tapped
		// last dash plays out in full.
		bool pending = letGo[n] > 0 && now - letGo[n] < tap && Dash_Meter.Affordable(pb);
		bool keep = letGo[n] > 0 && (pending || Dashing(n, pb, now));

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

	// A dash's full-speed stretch: Tap moves CSlideStartTime so PB's friction waits dash_slide_hold tics.
	private bool Dashing(int n, PlayerPawnBase pb, int now)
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

		if(!Dash_Meter.Affordable(pb))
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

		Dash_Meter.Spend(pb);

		double base = live ? pb.MaxGroundSpeed : run[n];
		double speed = max(pb.MaximumSlideSpeed, dash_slide_speed * base);

		if(back)
		{
			Name kick = KICK_TOKEN;

			pb.CanCSlide = true;
			pb.A_GiveInventory(kick);
			pb.A_StartSound("SlideKick/Start", SLIDE_CHANNEL);
		}

		pb.MaximumSlideSpeed = speed;
		pb.CSlideStartTime = now + Ticks(dash_slide_hold, pb) - PlayerPawnBase.CSLIDE_DURATION;
		pb.Vel.XY = speed * dir;
		endedAt[n] = 0;
		slid[n] = true;
		dashes[n]++;

		Dash_Meter.Feedback(pb);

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
		let cv = CVar.GetCVar('dash_slide', p);
		return cv && cv.GetBool();
	}

	// Every Service whose class name holds "Dash" hears each dash: GetInt("dash.slide", "dash" or "revive", the
	// dash's count this slide, its speed, the player's pawn).
	private void Announce(Actor pawn, String kind, int count, double speed)
	{
		Dash_Strikes.Notify("dash.slide", kind, count, speed, pawn);
	}

	private void Note(int n, String what)
	{
		if(dash_debug) Console.Printf("dash slide p%d tic %d: %s", n, level.maptime, what);
	}
}
