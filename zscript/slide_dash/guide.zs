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
	// CSlideInitiator); Run is a control, held or Always Run. The tap reads the Crouch button (BT_CROUCH), so its row
	// names +crouch: the crouch toggle never taps.
	private ui String Page()
	{
		let bd = CVar.GetCVar('pb_bd_slide', players[consoleplayer]);
		let on = CVar.GetCVar('slide_dash_enabled', players[consoleplayer]);
		String slide = (bd && bd.GetBool() ? "[+user4]" : "Run") .. " + [" .. Either("+crouch", "crouch") .. "]";

		return "HEAD;SLIDE DASH"
			.. (on && on.GetBool() ? "" : "|NOTE;Switched off. Options, Slide Dash.")
			.. "|TEXT;Mid-slide, let go of Crouch and press it again to dash: the slide speeds up and lasts longer."
			.. "|MOVE;Slide=" .. slide
			.. "|MOVE;Slide dash=" .. slide .. " -> [+crouch], [+crouch]"
			.. "|TEXT;Each dash uses a dash's charge.";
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
