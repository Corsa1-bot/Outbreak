# Map 3 THE LAB: wayfinding research (2026-12-18, Haiku 1)

Question: how do horror / zombie / lab maps make players always know where they are? Source quality is mixed
(fan wikis, vendor blogs, forum posts); each finding says how solid it is. The user's complaint: "players have no
clue where they are", "too many long corridors", "the map just lacks harmony".

1. Colour-coded corridors (Half-Life, Black Mesa). Fan wiki notes coloured lines run along corridors and stop at
   the related location. Solid for the fact, inference for the intent. Idea here: area-coloured floor stripes already
   exist; each stripe must END at the area it names (add a stripe end marker at each area entrance).
   Source: https://half-life.fandom.com/wiki/Black_Mesa_Research_Facility

2. Sameness causes "I have no idea where I am" (Black Mesa criticism, one player's blog about the many identical
   ducts and rooms). Anecdote, one source. Idea here: every long hall needs one thing that is not in the next hall
   (a notice wall, a serving line, a plan board). No two identical wall bays in a row without a landmark.
   Source: http://thenocturnalrambler.blogspot.com/2011/07/horrible-architectureengineering-in.html

3. A hub everything returns to, and named rooms by their feature (Der Riese: the Mainframe hub, every teleporter
   leads back; rooms named by features like "garage", "hangar"). Community guides, consistent across sources. Idea
   here: Decon Control is our hub. It gets a "YOU ARE HERE" plan board on its wall, so the first room tells the
   player the whole layout. Source: https://nazizombies.fandom.com/wiki/Der_Riese

4. Landmarks visible from several angles and distances; the player triangulates without thinking (level-design
   practitioner write-ups, several agreeing). Idea here: the canteen's menu board and serving line are tall or
   wide enough to read from the Decon junction; the notice wall reads from the Staff Hall's far end.
   Source: https://unity.com/blog/level-design-basics

5. "Reward and denial": show the goal, route out of sight, reveal it again closer (Unity). Idea here: the lit door
   signs already do the reveal; the accent light at each door frame (area colour) makes the doorway the thing you
   see first from a hall. Source: https://unity.com/blog/level-design-basics

6. Symmetric layouts and featureless open space destroy wayfinding (practitioner sources). Idea here: break the
   long halls with a colour and a prop, never two identical bays in a row, and give the canteen a serving line
   and a tipped trolley so its big dark room has a place to head for.
   Source: https://sinfullstudios.com/level-design-basics-guiding-players/

7. Restraint: too many reference points overload the player (same practitioner sources). Idea here: one landmark
   per area (not five), at most two boards per junction. The plan boards go only at the Decon hub and the canteen.

8. Lighting aimed at doorways and objectives is a cue; a small study found lit and landmarked levels had less
   frustration and faster completion than unlit ones (student study via a Scribd upload, provenance unverified,
   weak evidence). Idea here: one warm/cool PointLight per door, in the area's colour, so each area's colour reads
   in the dark.
   Source: https://www.scribd.com/document/71680218/Level-Design-Subconsciously-Guiding-the-Player

9. Hospital wayfinding: colour must not carry the whole message. Use colour plus words plus a floor-plan "you are
   here" board, and keep the palette to 6-8 colours (vendor blogs; Part W is the only standards-style source).
   Idea here: the plan boards repeat the stripe colours and carry the area names, so colour + text agree.
   Sources: https://www.healthfacilityguidelines.com/ViewPDF/ViewIndexPDF/iHFG_part_w_wayfinding_complete ,
   https://www.nicolsonassociates.com/blog/planning-color-coded-navigation-systems

10. Do not rely on red vs green as the only difference between two zones (same hospital sources). Idea here: our
    area colours are already far apart (cyan, green, amber, blue, orange, white, violet, magenta); no pair of
    neighbours is red/green. Keep it that way.

11. Silent Hill: the map was the main orientation tool ("your key to geographical orientation"). Strategy-guide
    based, one academic paper. Idea here: a plan board is the in-world map the game does not otherwise give.
    Source: https://www.researchgate.net/publication/348863234_Silent_Hill_The_Terror_Engine

12. Resident Evil 7: in-world signs (insignia on doors matching an item) guide without UI; its one big complaint was
    that there was only one route. Forum and blog sources, mixed. Idea here: keep routes many and signed; the door
    accent colour is our insignia.
    Source: https://goombastomp.com/learning-level-design-from-resident-evil-7/

## Picked for this pass (5-8 changes, see LabExtras.luau)
- Two YOU ARE HERE plan boards (Decon Control wall, cafeteria east wall): from Layout.Zones, area colours, labels.
- Canteen landmark: serving line + menu board on the east wall, a tipped trolley group in the dark west half.
- Staff Hall landmark: a notice board on the east wall (STAFF NOTICES), the hall's own identity.
- Door accent lights: one PointLight per door in the area colour (7 doors).
- Not done (no walls to spare or risk of route blocking): sector letters, more junction boards, door insignia.

Searches used: 7 web searches (one over the ~6 budget; the first two were thin).
