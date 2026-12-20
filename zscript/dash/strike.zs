// Project Brutality's dash meter, spent and shown as PB's own dash spends and shows it: the dash slide (Dash_Slide) and
// the dash roll (Dash_Service, asked by First Person Rolling) both pay through here.
class Dash_Meter play
{
	// The speed powerup that dashes free, through a variable: a literal converts at compile time (actor.zs:921).
	const FREE_DASH = "PB_PowerSpeed";

	// PB's dash feedback (PlayerPawn.zc:1761-1773): the dash sound on its channel, the screen effect PBHandler draws for
	// the interface event, and the camera shake for a dash's 10 tics.
	const DASH_CHANNEL = 69;
	const DASH_SHAKE_TICS = 10;

	// PB's own dash test (PlayerPawn.zc:1737): half the meter and no refill under way.
	play static bool Affordable(PlayerPawnBase pb)
	{
		return !pb.waiting && pb.dashCharge >= PlayerPawnBase.DASH_MAX_CHARGE / 2;
	}

	// A dash's cost (PlayerPawn.zc:1749-1756): half of the meter, all of a part-filled one, which then refills before the
	// next; nothing with PB's speed powerup.
	play static void Spend(PlayerPawnBase pb)
	{
		if (pb.dashCharge < PlayerPawnBase.DASH_MAX_CHARGE)
		{
			pb.waiting = true;
			pb.dashCharge = 0;
		}

		Name free = FREE_DASH;

		if (!pb.FindInventory(free))
			pb.dashCharge = max(0, pb.dashCharge - PlayerPawnBase.DASH_MAX_CHARGE / 2);
	}

	play static void Feedback(PlayerPawnBase pb)
	{
		pb.A_StartSound("player/dash", DASH_CHANNEL, CHANF_OVERLAP);
		EventHandler.SendInterfaceEvent(pb.PlayerNumber(), "PB_DashWhatchamacallit");
		pb.A_QuakeEx(2, 2, 2, DASH_SHAKE_TICS, 0, 1, "", QF_SCALEDOWN, rollintensity: 0.2);
	}
}

// One player's dash strikes: whether a dash roll runs, the window for presses after one, the window a dashed
// press's hits land in, and the monsters they hit.
class Dash_Player play
{
	bool rolling;
	int graceUntil;
	int heavyUntil;
	bool impacting;
	bool shown;
	Array<Actor> smashed;

	// The last tic PB's dash held its drop kick's window, and the Dash Punch's held frame: whether this window had one, the weapon layer and frame it holds, its length, and the layer's own scale and pivot to give back.
	int dashSeen;
	bool punched;
	PSprite held;
	State heldState;
	int heldTotal;
	Vector2 keptScale;
	Vector2 keptPivot;
	bool keptPercent;

	play static Dash_Player Make()
	{
		let b = new("Dash_Player");
		b.graceUntil = -1;
		b.heavyUntil = -1;
		b.dashSeen = -1000;
		return b;
	}
}

// Dash strikes: a punch just after a dash hits as hard as PB's drop kick, as a kick does after PB's own dash. A punch
// (Fire or AltFire with a melee weapon, PB's fists) while PB's dash holds PlayerDashed, its drop kick's window
// (PlayerPawn.zc:1772, :1787-1790; BaseWeapon_Melee.zsc DoKick), and a kick or punch out of a dash roll or up to
// dash_grace tics after one (First Person Rolling asks through Dash_Service) open a dash_reach window. In it each
// monster's first hit by one of PB's kicks or fist strikes does at least the drop kick's damage, the rest as
// ExtremePunches (MELEE.dec:1621-1649). A strike out of a roll gets its raise from First Person Rolling's impact, which
// asks "dash.ask.base" first and adds its own bonus on top.
class Dash_Strikes : EventHandler
{
	// PB's names, through variables: the dash's token, its berserk, the base class of every kick and fist strike
	// (MELEE.dec:1473, :1651), and the drop kick's damage type.
	const DASHED_TOKEN = "PlayerDashed";
	const BERSERK_TOKEN = "PB_PowerStrength";
	const PB_STRIKE = "KickAttack";
	const DROP_KICK_TYPE = "ExtremePunches";

	// The longest slowdown a window stretches by: Bullet Time X's dodge slows the player 14 times (its cvarinfo).
	const MAX_SLOW = 16.0;

	// A dash strike's camera jolt, in tics.
	const SHAKE_TICS = 6;

	// PB's fist strikes (MELEE.dec:1651-1700) start with this; MeleeStrikeSuperRound is a roundhouse kick
	// (pb-melee-identification).
	const FIST_PREFIX = "meleestrike";
	const ROUNDHOUSE = "meleestrikesuperround";

	// The Dash Punch's push toward the screen: the tics it takes to reach its full scale and to let it go.
	const PUNCH_EASE = 2.0;

	Dash_Player players_[MAXPLAYERS];

	Dash_Player PlayerOf(int n)
	{
		if (n < 0 || n >= MAXPLAYERS)
			return null;
		if (!players_[n])
			players_[n] = Dash_Player.Make();
		return players_[n];
	}

	clearscope static Dash_Strikes Get()
	{
		return Dash_Strikes(EventHandler.Find("Dash_Strikes"));
	}

	// Every Service whose class name holds "Dash" hears each dash: GetInt(what, its kind, a count, a speed, the pawn).
	// Arcade Doom's CSH_DashListener scores them; Dash_Service and Dash_Guide answer 0.
	play static void Notify(String what, String which, int count, double speed, Actor pawn)
	{
		let it = ServiceIterator.Find("Dash");
		Service sv;

		while ((sv = it.Next()))
			sv.GetInt(what, which, count, speed, pawn);
	}

	// Presses after PB's dash or a dash roll. Button edges: G_Ticker keeps oldbuttons before it copies the new command
	// (g_game.cpp:1278). A press First Person Rolling keeps for a roll's end reaches here as "dash.ask.strike".
	// A punch up to dash_grace tics after PB's dash lets go of its window counts too: PB holds it 7 tics
	// (PlayerPawn.zc:1787-1790), a tight gap between two keys.
	override void WorldTick()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo)
				continue;

			PlayerInfo p = players[n];
			let b = PlayerOf(n);
			Name dashed = DASHED_TOKEN;

			Hold(b, p);

			if (!dash_strike)
				continue;
			if (p.mo.FindInventory(dashed))
				b.dashSeen = level.maptime;

			int fresh = p.cmd.buttons & ~p.oldbuttons;
			Weapon w = p.ReadyWeapon;
			bool punch = (fresh & (BT_ATTACK | BT_ALTATTACK)) && w && w.bMeleeWeapon;
			bool kick = (fresh & BT_USER4) != 0;

			if (!punch && !kick)
				continue;

			if (level.maptime <= b.graceUntil)
				HitHard(n, kick ? "kick" : (fresh & BT_ATTACK) ? "fire" : "altfire", "after a dash roll");
			else if (punch && level.maptime <= b.dashSeen + Ticks(dash_grace, p.mo))
				HitHard(n, "dashpunch", "after a dash");
		}
	}

	// The Dash Punch: the first fist strike of a dash strike's window, left hand or right, any of PB's jabs, hooks,
	// uppercuts and backhands. The weapon layer already shows the frame the strike lands in, the punch's contact
	// frame; a tic later PB has moved on (measured on the jab: frame C as the strike spawns, D at the next WorldTick).
	override void WorldThingSpawned(WorldEvent e)
	{
		Actor strike = e.Thing;

		if (!strike || !strike.target || !strike.target.player || strike.target.player.mo != strike.target)
			return;

		String cls = strike.GetClassName();
		cls = cls.MakeLower();

		if (cls.Left(FIST_PREFIX.Length()) != FIST_PREFIX || cls == ROUNDHOUSE)
			return;

		let b = PlayerOf(strike.target.PlayerNumber());

		if (!b || b.punched || level.maptime > b.heavyUntil)
			return;

		b.punched = true;
		Grab(b, strike.target.player);
	}

	// Holds the Dash Punch's contact frame dash_punch_hold tics longer. Bullet Time X slows the weapon layer's tics
	// itself.
	void Grab(Dash_Player b, PlayerInfo p)
	{
		Release(b);

		PSprite psp = p.FindPSprite(PSP_WEAPON);

		if (!psp || !psp.CurState || psp.Tics <= 0)
			return;

		psp.Tics += dash_punch_hold;
		b.held = psp;
		b.heldState = psp.CurState;
		b.heldTotal = psp.Tics;
		b.keptScale = psp.scale;
		b.keptPivot = psp.pivot;
		b.keptPercent = psp.bPivotPercent;
		psp.pivot = (0.5, 0.5);
		psp.bPivotPercent = true;
		Note(p.mo.PlayerNumber(), String.Format("dash punch held %d tics, frame %d", psp.Tics, psp.Frame));
	}

	// While the frame holds, the fist pushes toward the screen, up to dash_punch_reach times its size, easing in and out
	// over PUNCH_EASE tics. Gives the layer's scale and pivot back the tic PB moves it on.
	void Hold(Dash_Player b, PlayerInfo p)
	{
		if (!b.held)
			return;

		PSprite psp = b.held;

		if (psp.bDestroyed || psp.CurState != b.heldState || psp.Tics <= 0)
		{
			Release(b);
			return;
		}

		double rise = (b.heldTotal - psp.Tics + 1) / PUNCH_EASE;
		double fall = psp.Tics / PUNCH_EASE;
		double push = min(1.0, min(rise, fall));

		psp.scale = b.keptScale * (1.0 + (dash_punch_reach - 1.0) * push);
	}

	void Release(Dash_Player b)
	{
		PSprite psp = b.held;

		b.held = null;
		b.heldState = null;

		if (!psp || psp.bDestroyed)
			return;

		psp.scale = b.keptScale;
		psp.pivot = b.keptPivot;
		psp.bPivotPercent = b.keptPercent;
	}

	// Opens the window a dashed press's hits land in: dash_reach tics, from a press to PB's slowest strike's hit (its
	// hook lands 9 tics in, its drop kick 8).
	void HitHard(int n, String which, String why)
	{
		let b = PlayerOf(n);
		let pawn = players[n].mo;

		if (!b || !pawn)
			return;

		b.heavyUntil = level.maptime + Ticks(dash_reach, pawn);
		b.smashed.Clear();
		b.shown = false;
		b.punched = false;
		Notify("dash.strike", which, 1, 0, pawn);
		Note(n, String.Format("dash strike %s %s", which, why));
	}

	// A dash roll ended: punches and kicks still count for dash_grace tics.
	void RollEnded(int n)
	{
		let b = PlayerOf(n);
		let pawn = players[n].mo;

		if (!b || !pawn)
			return;

		b.rolling = false;
		b.graceUntil = level.maptime + Ticks(dash_grace, pawn);
	}

	// A dash strike's raise for a hit: the drop kick's damage when this player's window is open, this monster is new to
	// it and the inflictor is one of PB's kicks or fist strikes; else 0. The monster is marked, so this handler's own
	// WorldThingDamaged leaves the hit alone.
	int Base(int n, Actor mo, Actor inflictor, Name inflictorClass, int raw)
	{
		let b = PlayerOf(n);
		let pawn = players[n].mo;

		if (!b || !pawn || !mo || level.maptime > b.heavyUntil || b.smashed.Find(mo) != b.smashed.Size())
			return 0;
		if (!(inflictor ? Descends(inflictor.GetClass(), PB_STRIKE) : Descends((class<Object>)(inflictorClass), PB_STRIKE)))
			return 0;

		b.smashed.Push(mo);
		return max(raw, DropKickDamage(pawn));
	}

	// A dash strike's first hit on each monster outside a strike out of a roll: topped up to the drop kick's damage as
	// ExtremePunches, the impact sound and a jolt once, the monster's frame held dash_stop tics. The sums run in the
	// strike's own damage (RawDamage); the monster's factors and PB's scaling then apply to the extra as they did to the hit.
	// A PB death can delete the monster inside DamageMobj (meteor_smash CLAUDE.md).
	override void WorldThingDamaged(WorldEvent e)
	{
		let source = e.DamageSource;

		if (!source || !source.player || e.Thing == source)
			return;

		int n = source.PlayerNumber();
		let b = PlayerOf(n);
		Actor mo = e.Thing;

		if (!b || b.impacting || !mo || !mo.bISMONSTER || level.maptime > b.heavyUntil)
			return;
		if (b.smashed.Find(mo) != b.smashed.Size() || !e.Inflictor || !Descends(e.Inflictor.GetClass(), PB_STRIKE))
			return;

		b.smashed.Push(mo);

		if (!b.shown)
		{
			b.shown = true;
			source.A_StartSound("dash/strike", CHAN_AUTO, CHANF_OVERLAP);
			source.A_QuakeEx(2, 2, 2, SHAKE_TICS, 0, 1, "", QF_SCALEDOWN, rollintensity: 0.6);
		}

		if (mo.bDestroyed || mo.health <= 0)
			return;

		int raw = RawDamage(e.Inflictor, e.Damage);
		int extra = DropKickDamage(source) - raw;

		if (extra > 0)
		{
			b.impacting = true;
			mo.DamageMobj(source, source, extra, DROP_KICK_TYPE);
			b.impacting = false;
		}

		if (mo && !mo.bDestroyed && mo.health > 0 && mo.tics > 0)
			mo.tics += Ticks(dash_stop, source);

		Note(n, String.Format("dash strike hit: %d landed of %d, +%d", e.Damage, raw, extra));
	}

	// PB's drop kick's damage, its berserk one with PB's berserk (MELEE.dec:1641-1649).
	play static int DropKickDamage(Actor pawn)
	{
		Name berserk = BERSERK_TOKEN;
		return pawn.FindInventory(berserk) ? dash_damage_berserk : dash_damage;
	}

	// A hit's damage before the monster's factors: PB's strikes define theirs exactly (Damage (16), MELEE.dec), a damage
	// function GetMissileDamage runs (gzdoom-rt p_mobj.cpp:3119-3149; a parenthesized value stores DamageVal -1,
	// thingdef_parse.cpp:684-691); anything else, what landed.
	play static int RawDamage(Actor inflictor, int landed)
	{
		if (!inflictor || !Descends(inflictor.GetClass(), PB_STRIKE))
			return landed;

		int raw = inflictor.GetMissileDamage(0, 1);
		return raw > 0 ? raw : landed;
	}

	// Whether a class is `ancestor` or derives from it. PB's strikes are DECORATE classes, which ZScript cannot name, so
	// the class is looked up through a variable.
	clearscope static bool Descends(class<Object> c, Name ancestor)
	{
		class<Object> base = (class<Object>)(ancestor);

		for (; c && base; c = c.GetParentClass())
		{
			if (c == base)
				return true;
		}
		return false;
	}

	// A window of `base` tics in the player's time: Bullet Time X divides the player's Speed while it runs
	// (BulletTime.zs:1098, :1178).
	clearscope static int Ticks(int base, Actor pawn)
	{
		double normal = pawn.Default.Speed;
		double slow = pawn.Speed > 0 && normal > pawn.Speed ? min(normal / pawn.Speed, MAX_SLOW) : 1.0;
		return int(base * slow + 0.5);
	}

	clearscope static void Note(int n, String what)
	{
		if (dash_debug)
			Console.Printf("dash p%d tic %d: %s", n, level.maptime, what);
	}
}

// Answers First Person Rolling's requests (the "dash.ask." words; the roll names no class of this module) and other
// mods' questions, the pawn as objectArg unless noted.
//   dash.ask.roll       Roll pressed mid-roll: 1 when dash_roll is on and PB's meter pays; plays PB's dash feedback.
//   dash.ask.rollspeed  GetDouble: the push a dash surges to (dash_roll_speed); dash.ask.rollend, the push at the join.
//   dash.ask.strike     a strike out of a dash roll (intArg 1) or a melee press with the gun up in one (0): opens the
//                        dash strike; 1 asks the roll to make a kick PB's drop kick.
//   dash.ask.rollend    a dash roll ended without running on.
//   dash.ask.base       a strike out of a roll landed: stringArg the inflictor's class, intArg its damage, doubleArg the
//                        player's number, objectArg the monster; answers the raised damage or 0.
//   dash.state          1 << 2 while a dash roll runs, 1 << 6 while a dash strike's window is open, 1 << 7 while the
//                        Dash Punch holds its frame.
//   dash.topup          1 while this module's own extra damage is dealt.
class Dash_Service : Service
{
	override int GetInt(String request, string stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request.Left(5) != "dash.")
			return 0;

		let h = Dash_Strikes.Get();

		if (!h)
			return 0;

		if (request == "dash.ask.base")
		{
			int n = int(doubleArg);
			return n >= 0 && n < MAXPLAYERS ? h.Base(n, Actor(objectArg), null, stringArg, intArg) : 0;
		}

		let pawn = PlayerPawn(objectArg);

		if (!pawn || !pawn.player)
			return 0;

		int n = pawn.PlayerNumber();
		let b = h.PlayerOf(n);

		if (request == "dash.ask.roll")
			return Roll(h, b, pawn, stringArg, intArg);
		if (request == "dash.ask.strike")
		{
			if (!dash_strike)
				return 0;
			h.HitHard(n, stringArg, intArg ? "out of a dash roll" : "in a dash roll");
			return 1;
		}
		if (request == "dash.ask.rollend")
		{
			h.RollEnded(n);
			return 0;
		}
		if (request == "dash.state")
			return (b.rolling ? 4 : 0) | (level.maptime <= b.heavyUntil ? 64 : 0) | (b.held ? 128 : 0);
		if (request == "dash.topup")
			return b.impacting ? 1 : 0;
		return 0;
	}

	override double GetDouble(String request, string stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request == "dash.ask.rollspeed")
			return dash_roll_speed;
		if (request == "dash.ask.rollend")
			return dash_roll_end;
		return 0;
	}

	// The dash roll: PB's meter pays as for PB's dash, PB's dash sound, screen effect and shake play, and the roll's
	// place in its chain goes out as "dash.roll".
	private play int Roll(Dash_Strikes h, Dash_Player b, PlayerPawn pawn, String kind, int chain)
	{
		let pb = PlayerPawnBase(pawn);
		let cv = CVar.GetCVar('dash_roll', pawn.player);
		int n = pawn.PlayerNumber();

		if (!pb || !cv || !cv.GetBool())
			return 0;

		if (!Dash_Meter.Affordable(pb))
		{
			Dash_Strikes.Note(n, String.Format("dash roll refused: dash charge %d of %d%s", pb.dashCharge,
												PlayerPawnBase.DASH_MAX_CHARGE, pb.waiting ? ", refilling" : ""));
			return 0;
		}

		Dash_Meter.Spend(pb);
		Dash_Meter.Feedback(pb);
		b.rolling = true;
		Dash_Strikes.Notify("dash.roll", kind, chain, dash_roll_speed, pawn);
		Dash_Strikes.Note(n, String.Format("dash roll %d, charge left %d", chain, pb.dashCharge));
		return 1;
	}
}
