-- Blackwell Asylum Patient Files (Map 2 lore, PDF page 5): one note per FileSpot_<n> anchor (Build/BlackwellHooks).
-- What happened at Blackwell, and a hint at what lies behind the Sub-Level B vault door (it came from below).
-- Shown by client UI/PatientFile; found ones are saved per player (Services/Pickups). Keep each Body short: it is read
-- mid-match. Order = the anchors' numbers (1 = the ground floor hall ... 7 = Sub-Level B).
return {
	[1] = {
		Title = "ADMISSION CARD - PATIENT 0113",
		Stamp = "BLACKWELL ASYLUM - RECEPTION",
		Body = "Brought in by two men from the county works, no papers. Found in the drainage tunnel under Mill Road, "
			.. "soaked, talking about 'the warm floor'. Bit an orderly during intake. The bite wound on the orderly "
			.. "has not closed. Sedated and moved to the seclusion ward on the Warden's order.",
	},
	[2] = {
		Title = "NURSE'S LOG - RECREATION HALL",
		Stamp = "NIGHT SHIFT",
		Body = "Eleven patients would not sit for the evening hymn. They stood at the windows facing the garden and did "
			.. "not blink. When the lights failed at nine they all turned at once toward the stairs to the basement. "
			.. "Dr. Hale says it is a shared delusion. I have asked to be moved to the day shift.",
	},
	[3] = {
		Title = "THEATRE REQUISITION - DR. A. HALE",
		Stamp = "OPERATING THEATRE",
		Body = "Request twelve restraint jackets, forty ampoules of adrenaline and a second generator line for the "
			.. "lower levels. The Warden has approved the procedures. Subjects who wake during surgery are to be "
			.. "jacketed, not sedated: sedation slows the change and the change is what we are paid to record.",
	},
	[4] = {
		Title = "RECORDS STORE - TRANSFER LIST",
		Stamp = "CLASSIFIED - DO NOT FILE",
		Body = "Forty-one patients listed as 'transferred' in March. There is no receiving hospital on any form. "
			.. "Every transfer slip carries the same signature and the same destination code: SUB-B / V. "
			.. "The lift to Sub-Level B was bricked up in April. Nobody here remembers ordering it.",
	},
	[5] = {
		Title = "ELECTROTHERAPY NOTES - SESSION 9",
		Stamp = "ELECTROTHERAPY SUITE",
		Body = "Current applied at full strength. The subject did not convulse; it smiled. Heart stopped for six "
			.. "minutes, then restarted on its own and the subject asked for 'the man below'. The defibrillator "
			.. "units bring them back too well. Recommend they are locked away from the wards.",
	},
	[6] = {
		Title = "MORGUE LEDGER - LAST PAGE",
		Stamp = "BASEMENT MORGUE",
		Body = "Drawers 4 through 19 report movement after midnight. Bodies tagged on Monday were found on Tuesday "
			.. "in the generator hall, facing the floor drain. The drain is warm to the touch. Something under the "
			.. "morgue is calling them home, and the Warden keeps the only key.",
	},
	[7] = {
		Title = "THE WARDEN'S LETTER",
		Stamp = "SUB-LEVEL B - SEALED",
		Body = "To whoever opens this door: Blackwell was never the source. We were the lid. The tunnel behind the "
			.. "vault runs down further than any map of this county, to rooms we did not build and machines we did "
			.. "not make. I built the key in four parts so no single man could go down alone. Do not go down.",
	},
}
