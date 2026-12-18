// Slide Dash's SKILLS page for any device with a guide (pda_themes docs/skills.md), in the shape of the PDA's own
// (pda/pda_classes/screens/pdapages.txt): the rule, the moves as MOVE rows with the player's keys, the cost.
// Service is an engine class, so this file needs only the engine.
class SlideDash_Guide : Service
{
	override String GetStringUI(String request, String s, int i, double d, Object o, Name n)
	{
		if(request == "guide.for") return "skills";
		if(request == "guide.entries") return "SLIDE DASH;slide_dash";
		if(request == "guide.page" && s == "slide_dash") return Page();
		return "";
	}

	// PB slides on Crouch while running, or while holding Kick with its pb_bd_slide on (PlayerPawn.zc
	// CSlideInitiator); Run is a control, held or Always Run. The tap reads the Crouch button (BT_CROUCH), so its
	// presses name +crouch: the crouch toggle never taps. The chain is the owner's rhythm, "run -> crouch, crouch,
	// crouch", each tap the next press of the series. The clip and the media column follow Meteor Smash's pages.
	private ui String Page()
	{
		let bd = CVar.GetCVar('pb_bd_slide', players[consoleplayer]);
		let on = CVar.GetCVar('slide_dash_enabled', players[consoleplayer]);
		let tap = CVar.FindCVar('slide_dash_tap');
		String slide = (bd && bd.GetBool() ? "[+user4]" : "Run") .. " + [" .. Either("+crouch", "crouch") .. "]";

		// Bullet Time X by its handler's class, looked up at run time through a variable.
		Name btx = 'BulletTime';
		bool slowmo = (class<Object>)(btx) != null;

		return "HEAD;SLIDE DASH|MEDIA;LEFT"
			.. (on && on.GetBool() ? "" : "|NOTE;Switched off. Options, Slide Dash.")
			.. "|TEXT;Tapping Crouch mid-slide with an available dash charge triggers a Slide Dash."
			.. "|MOVE;Slide=" .. slide
			.. "|MOVE;Slide dash=" .. slide .. ", [+crouch]"
			.. "|MOVE;Double dash=" .. slide .. ", [+crouch], [+crouch]"
			.. "|TEXT;" .. String.Format("Each dash uses one of the dash meter's two charges. Tap within %.2f s of letting go.",
										 (tap ? tap.GetInt() : 0) / double(TICRATE))
			.. (slowmo ? "|TEXT;Bullet Time X: the timing stretches with the slowdown." : "")
			.. "|VIDEO;clips/slide_dash.ivf";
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
