# Map 3 THE LAB: radio script

Every radio call of a Lab run, in the order a run meets them. Code: `src/shared/Config/Radio.luau` (Lab<key> lines: chunks, words, voice end, delay), texts also in `Config/Lab.PA` (keep in step), clips `tools/vo/out/RadioLab<Key>.ogg`, ids `Config/Sounds` RadioLab* (group 64639297).

Who speaks (decided 2026-12-19):
- **Evac Command**, the Map 1/2 radio man, is the players' contact. He runs the objectives ("what now"), the round-start ambient calls and the fight call. Voice: `tools/vo/radio.py`, en-US-GuyNeural +0% -8Hz, MAX_PAUSE 0.42 (intro +3%, 0.4).
- **The lab PA** is the facility itself: containment, restraints and system states. It is cold and impersonal, and it never says what to do next. Subtitle label "PA:". Voice: en-GB-SoniaNeural -6% -2Hz, MAX_PAUSE 0.45, same radio chain.
- Rule: every objective beat ends with Evac Command saying what to do next. A PA line only reports a state.

Who plays them:
- Intro: client UI/RoundIntro, in round 1, instead of Last Stop's call.
- Round starts: `Config/Lab.RoundPA`, said by Services/LabContainment.
- Beats: Services/Lab `say(key)`.
- Breach: LabContainment.

All calls go to Services/Radio, then the client queue, then UI/RoundIntro.radio, which shows the subtitle and the walkie panel, ducks the music and plays one call at a time. Each call plays once a match.

| # | Trigger | Who | Line | Voice | Clip / asset |
|---|---|---|---|---|---|
| 1 | round 1 (UI/RoundIntro, instead of Last Stop's call) | Evac Command | "Evac Command. You're in the lab under Blackwell. The lift out needs power... start with the coolant cells." | 6.3 s | RadioLabIntro 101520681301288 |
| 2 | round 1 start, after the intro (Config/Lab.RoundPA) | PA | "Containment nominal. Coolant reserves low. Recover three coolant cells." | 5.5 s | RadioLabNominal 106795750616101 |
| 3 | the 3rd coolant cell in the rig | Evac Command | "That's three cells in the rig. Throw the backup switch right beside it." | 3.9 s | RadioLabCells 105179053390582 |
| 4 | the backup switch thrown | Evac Command | "Lights are back. The server room door will open for you now." | 3.5 s | RadioLabBackup 109093401690987 |
| 5 | the Night Guard's access code picked up | Evac Command | "That's the guard's access code. Take it to the server terminals and start the uploads." | 4.6 s | RadioLabCode 108996956512631 |
| 6 | upload 1/3 done | Evac Command | "First upload's in. Two terminals to go." | 2.9 s | RadioLabUpload1 72355030454120 |
| 7 | upload 2/3 done | Evac Command | "Second one's done. One more." | 2.4 s | RadioLabUpload2 85459251109541 |
| 8 | upload 3/3 done | Evac Command | "All three uploads are in. Next it wants the reactor rod... and the Containment Chief is carrying it." | 5.6 s | RadioLabRing 120570890929437 |
| 9 | the Containment Chief dies (the Rod Bay panel goes READY) | Evac Command | "The Chief's down. Grab the reactor rod, then open the Rod Bay at its panel." | 4.5 s | RadioLabRod 84956480010963 |
| 10 | the Rod Bay rolled open at its panel | Evac Command | "Rod Bay's open. Get that rod up to the crane on the top ring." | 3.7 s | RadioLabRodOpen 133097698190381 |
| 11 | the rod loaded at the crane | PA | "Rod lowering. Hold the core until the reactor stabilises." | 4.0 s | RadioLabLower 73666467000300 |
| 12 | full power | Evac Command | "Full power! The Vault Cell's live... and something in the big tank just woke up." | 4.4 s | RadioLabFull 124445724487190 |
| 13 | the Overgrown dies (the Observatory stair panel goes READY) | Evac Command | "The thing from the tank is dead, and the observatory stair unlocked. Open it at its panel." | 5.3 s | RadioLabObs 130725014568564 |
| 14 | the Observatory stair rolled open | Evac Command | "You're into the observatory. The Director runs this place... and he holds the lift keycard." | 5.2 s | RadioLabObsOpen 123243376981765 |
| 15 | the Director rips the reactor cables | PA | "Reactor cables severed. Containment field on backup." | 3.7 s | RadioLabCut 109102831326215 |
| 16 | the Director's keycard picked up | Evac Command | "You've got his keycard. But the lift has no power... the column is draining all of it." | 4.7 s | RadioLabKeycard 92940429449421 |
| 17 | round 19 start | PA | "Warning. Restraint failure. Five of six holding." | 4.3 s | RadioLabClamp1 98840833565265 |
| 18 | round 21 start | PA | "Lift power rerouted. Containment priority overridden." | 4.0 s | RadioLabReroute 89273948371349 |
| 19 | round 22 start | PA | "Restraint failure. Three of six holding." | 3.2 s | RadioLabClamp3 126050373233148 |
| 20 | round 23 start | PA | "Containment critical. All personnel, evacuate." | 3.8 s | RadioLabEvacuate 119819766866015 |
| 21 | round 24 start | PA | "One restraint holding." | 1.6 s | RadioLabClamp5 70765429479343 |
| 22 | round 25 start | PA | "Containment failure. Subject Zero is loose." | 3.5 s | RadioLabBreakout 134713310522737 |
| 23 | the breakout runs (LabCore.breakout) | Evac Command | "It's loose! Shoot the chain anchors on the middle ring... then drop the rod on it." | 4.4 s | RadioLabFight 132693832183688 |
| 24 | Subject Zero dies | Evac Command | "It's down! The lift's got power. Keycard in, and everybody on!" | 4.7 s | RadioLabLiftPower 129614872180865 |
| 25 | a containment breach (r16-24) | PA | "Containment breach. Specimen release detected." | 3.4 s | RadioLabBreach 113038346744351 |
| 26 | round 3 start | Evac Command | "Hear that heartbeat? It's coming from the core. Don't hang around the glass." | 4.5 s | RadioLabAmb3 107756881457158 |
| 27 | round 8 start | Evac Command | "We're watching the lab feed. Whatever's in that column is watching you back." | 3.9 s | RadioLabAmb8 109519031785396 |
| 28 | round 12 start | Evac Command | "Keep moving. Every round you're down there, containment slips a little more." | 4.1 s | RadioLabAmb12 79202791618941 |
| 29 | round 17 start | Evac Command | "Those restraints won't hold forever. When it breaks out, you'll need everything you've got." | 4.8 s | RadioLabAmb17 85399648575184 |
