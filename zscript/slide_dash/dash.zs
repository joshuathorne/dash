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

	// PB's tokens, named through variables: a literal converts at compile time (actor.zs:921).
	const KICK_TOKEN = "CanSlideKick";
	const FREE_DASH = "PB_PowerSpeed";

	// PB's dash feedback (PlayerPawn.zc:1761-1773): the dash sound on its channel, the screen effect PBHandler
	// draws for the interface event, and the camera shake for a dash's 10 tics.
	const DASH_CHANNEL = 69;
	const DASH_SHAKE_TICS = 10;

	// The slide's own start sound and channel (PlayerPawn.zc:1173), for a slide the dash brings back.
	const SLIDE_CHANNEL = 32;

	// CSlideMove's look ahead (PlayerPawn.zc:1231-1238): a wall or a body this close ends the slide.
	const AHEAD = 100.0;

	override void WorldTick()
	{
		for(int n = 0; n < MAXPLAYERS; n++)
		{
			if(playeringame[n]) Think(n);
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
		bool down = (p.cmd.buttons & BT_CROUCH) != 0;
		bool was = (p.oldbuttons & BT_CROUCH) != 0;
		bool sliding = pb.CanCSlide;

		if(sliding && !slid[n]) dashes[n] = 0;
		if(sliding) run[n] = pb.MaxGroundSpeed;
		if(slid[n] && !sliding && holding[n]) endedAt[n] = now;
		slid[n] = sliding;

		if(down)
		{
			if(!was && letGo[n] > 0 && now - letGo[n] <= slide_dash_tap) Tap(n, pb, now);

			letGo[n] = 0;

			// Armed while the slide runs: PB's CheckCrouch reads crouching before the button (PlayerPawn.zc:1069-1076),
			// so on the tic Crouch is let go the crouch still holds and CSlideMove keeps the slide. While the button
			// is down CheckCrouch zeroes it each tic, so this only matters on the release.
			Hold(n, pb.CanCSlide);
			return;
		}

		if(was && holding[n]) letGo[n] = now;

		bool keep = letGo[n] > 0 && now - letGo[n] < slide_dash_tap;

		Hold(n, keep);

		if(!keep)
		{
			letGo[n] = 0;
			endedAt[n] = 0;
		}
	}

	// Crouch pressed again within the tap: dash the slide, or bring back one that ran out under the hold.
	private void Tap(int n, PlayerPawnBase pb, int now)
	{
		bool live = pb.CanCSlide;
		bool back = !live && endedAt[n] > 0 && now - endedAt[n] <= slide_dash_tap && pb.player.onground;

		if(!live && !back)
		{
			Note(n, "tap after the slide ended");
			return;
		}

		// PB's own dash test (PlayerPawn.zc:1737): half the meter and no refill under way.
		if(pb.waiting || pb.dashCharge < PlayerPawnBase.DASH_MAX_CHARGE / 2)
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
		pb.CSlideStartTime = now + slide_dash_hold - PlayerPawnBase.CSLIDE_DURATION;
		pb.Vel.XY = speed * dir;
		endedAt[n] = 0;
		slid[n] = true;
		dashes[n]++;

		pb.A_StartSound("player/dash", DASH_CHANNEL, CHANF_OVERLAP);
		EventHandler.SendInterfaceEvent(n, "PB_DashWhatchamacallit");
		pb.A_QuakeEx(2, 2, 2, DASH_SHAKE_TICS, 0, 1, "", QF_SCALEDOWN, rollintensity: 0.2);

		Note(n, String.Format("%s %d: speed %.1f (%.2fx run), charge %d", back ? "revive" : "dash", dashes[n],
							  speed, speed / max(1.0, base), pb.dashCharge));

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
}
