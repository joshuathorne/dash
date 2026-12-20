// Dash's SKILLS page for any device with a guide (pda_themes docs/skills.md), in the shape of the PDA's own
// (pda/pda_classes/screens/pdapages.txt): the moves as MOVE rows with the player's keys, the cost, the clip.
// Service is an engine class, so this file needs only the engine.
class Dash_Guide : Service
{
	override String GetStringUI(String request, String s, int i, double d, Object o, Name n)
	{
		if (request == "guide.for")
			return "skills";
		if (request == "guide.entries")
			return "DASH;dash";
		if (request == "guide.page" && s == "dash")
			return Page();
		return "";
	}

	// PB slides on Crouch while running, or while holding Kick with its pb_bd_slide on (PlayerPawn.zc
	// CSlideInitiator); Run is a control, held or Always Run. The tap reads the Crouch button (BT_CROUCH), so its
	// presses name +crouch: the crouch toggle never taps. The slide chain is the owner's rhythm, "run -> crouch, crouch,
	// crouch", each tap the next press of the series. PB's dash is +user3, its kick +user4 (PB KEYCONF); First Person
	// Rolling's key is fproll. The clip and the media column follow Meteor Smash's pages.
	private ui String Page()
	{
		let bd = CVar.GetCVar('pb_bd_slide', players[consoleplayer]);
		let tap = CVar.FindCVar('dash_slide_tap');
		String slide = (bd && bd.GetBool() ? "[+user4]" : "Run") .. " + [" .. Either("+crouch", "crouch") .. "]";

		// First Person Rolling and Bullet Time X by their handlers' classes, looked up at run time through a variable.
		Name fproll = 'FPRoll_Handler';
		Name btx = 'BulletTime';
		bool rolls = (class<Object>)(fproll) != null;
		bool slowmo = (class<Object>)(btx) != null;
		bool rolling = rolls && On('dash_roll');
		bool strikes = On('dash_strike');

		return "HEAD;DASH|MEDIA;LEFT"
			.. "|TEXT;Each dash uses one of the dash meter's two charges."
			.. (On('dash_slide') ? "|MOVE;Dash slide=" .. slide .. ", [+crouch]" : "")
			.. (On('dash_slide') ? "|MOVE;Double dash slide=" .. slide .. ", [+crouch], [+crouch]" : "")
			.. (rolling ? "|MOVE;Dash roll=[fproll], [fproll]" : "")
			.. (strikes ? "|MOVE;Dash punch=[+user3] -> [+attack]|MOVE;Dash punch, right hand=[+user3] -> [+altattack]" : "")
			.. (rolling && strikes ? "|MOVE;Dash roll kick=[fproll], [fproll] -> [+user4]" : "")
			.. (On('dash_slide') ? String.Format("|TEXT;Dash slide: tap Crouch within %.2f s of letting go.",
												   (tap ? tap.GetInt() : 0) / double(TICRATE)) : "")
			.. (strikes ? "|TEXT;Dash strikes: a punch right after a dash, or a kick or punch out of a dash roll, hits as hard as a dropkick. The fist stays out at full reach a moment longer." : "")
			.. (slowmo ? "|TEXT;Bullet Time X: the timing stretches with the slowdown." : "")
			.. "|LINK;Settings=DashMenu"
			.. "|VIDEO;clips/dash_slide.ivf";
	}

	// A switch as this machine sees it: the console player's own for a user setting, the host's for a server one.
	private ui static bool On(Name option)
	{
		let cv = CVar.FindCVar(option);
		return cv && cv.GetBool();
	}

	// `first` when a key is bound to it, else `second` when one is, else `first` (drawn UNBOUND).
	private ui String Either(String first, String second)
	{
		return Bound(first) || !Bound(second) ? first : second;
	}

	private ui bool Bound(String cmd)
	{
		int k1, k2;
		[k1, k2] = Bindings.GetKeysForCommand(cmd);
		return k1 || k2;
	}
}
