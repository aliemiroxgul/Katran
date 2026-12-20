"""Katran ara sahneleri v2: noir foto-roman stili (neo-noir grafik roman, boyanmış fotoğraf görünümü).

python -I hazirla.py            # her panel için <ad>/istem.txt + refs.txt yazar
Sheet'ler önce üretilir (sheet_katran2, sheet_ak2); paneller onları referans alır.
"""
import pathlib, shutil

H = pathlib.Path(__file__).resolve().parent
ESKI = H.parent / "hikaye"

STIL = (
    "VISUAL STYLE (whole story, must match exactly across all panels): a gritty neo-noir graphic novel built from staged, "
    "heavily retouched photographs, like a photo-comic shot on a film set and painted over: photo-real tangible materials "
    "(wet asphalt, cracked brick, rusted iron, glossy liquid tar, porcelain), harsh single-source hard lighting, deep crushed "
    "blacks, strong chiaroscuro, faint film grain, a thin dark ink edge line around the main figures, slightly desaturated "
    "palette. Cinematic camera: low angles, tight close-ups or dramatic wide shots, shallow but natural depth. "
    "The characters are not humans: they are creatures made of real physical material, photographed as if they were real props "
    "on the set. It must NOT look like a cartoon, NOT anime, NOT children's book art, NOT pixel art, NOT a clean 3D render, "
    "NOT glossy AI concept art: no lens flare, no bokeh balls, no random extra characters. Absolutely no text, no letters, "
    "no numbers, no speech bubbles, no captions, no sound-effect lettering, no logos, no watermark, no signature, no panel "
    "borders: one single picture filling the whole canvas edge to edge."
)
GRI = ("The whole world in this picture is DRAINED OF COLOUR: every surface is neutral grayscale (zero hue, no sepia, no blue tint)")
KATRAN = ("Katran (see sheet_katran2.png): a small hunched creature of glossy black liquid tar, big bulbous head merged into a "
          "pear-shaped body, no neck, short stumpy legs, long thin dripping arms, NO mouth, two small round glowing white eyes; "
          "tar drips slide off him. Keep him exactly on-model")
AK = ("Ak (see sheet_ak2.png): Katran's colour-opposite twin, same anatomy but a smooth chalk-white porcelain body with fine "
      "hairline cracks, two small pure black eyes, NO mouth, tall arrogant upright posture, a thin dark leather tool belt with "
      "a brass wrench. Keep him exactly on-model")

def is_(ad, boyut, metin, refs):
    d = H / ad
    d.mkdir(exist_ok=True)
    for r in refs:
        for kaynak in (H / r.rsplit(".", 1)[0] / r, ESKI / r.rsplit(".", 1)[0] / r, ESKI / "panel" / r):
            if kaynak.exists() and not (d / r).exists():
                shutil.copy2(kaynak, d / r)
                break
    (d / "refs.txt").write_text("\n".join(refs) + "\n", encoding="utf-8")
    (d / "istem.txt").write_text(
        f"Using your image generation tool, create one {boyut} image and save it as {ad}.png in the current directory. "
        f"Do not write any other file. {metin} {STIL}", encoding="utf-8")

SHEET = []
SHEET.append(("sheet_katran2", "1536x1024", "This is a CHARACTER MODEL SHEET for the story panels of the game 'Katran'. "
    "Redraw the creature from the attached old sheet_katran.png in the new visual style below, keeping his exact design: " + KATRAN +
    ". Show him four times side by side on a plain dark charcoal studio backdrop, full body, same scale: front view, side view "
    "facing right, three-quarter view, and a close-up of the head. He is made of real glossy liquid tar with wet specular "
    "highlights and slow drips; the eyes are the only light source on him.", ["sheet_katran.png"]))
SHEET.append(("sheet_ak2", "1536x1024", "This is a CHARACTER MODEL SHEET for the story panels of the game 'Katran'. "
    "Redraw the creature from the attached old sheet_ak.png in the new visual style below, keeping his exact design: " + AK +
    ". Show him four times side by side on a plain light gray studio backdrop, full body, same scale: front view, side view "
    "facing left, three-quarter view, and a close-up of the head with a cold, contemptuous look. He is made of real glazed "
    "porcelain with soft reflections.", ["sheet_ak.png"]))

K = ["sheet_katran2.png"]; A = ["sheet_ak2.png"]; KA = K + A
P = []
P.append(("g1_renkli_sehir", "A wide establishing shot of an old city street at golden-hour dusk, FULL WARM COLOUR (this is the "
    "world before the colours were stolen): red-brick and ochre tenements with green shutters, flower boxes, amber windows, iron "
    "street lamps with warm orange light, laundry lines, a striped bakery awning, a mailbox, crates, a bench with a sleeping orange cat. "
    "Far in the upper-left third of the frame, on a hill by the sea, stands a tall cold WHITE lighthouse, the only pale thing in the "
    "picture. Peaceful, nostalgic, the calm before something bad. No characters.", []))
P.append(("g2_katran_mutlu", "FULL WARM COLOUR (the world before). Night street with warm lamplight, colourful shuttered houses. "
    + KATRAN + ". He sits relaxed on the kerb right under a warm orange street lamp, the light does not hurt him, two moths circle the lamp. "
    "A quiet, content moment. He is placed in the lower middle of the frame.", K))
P.append(("g3_ak_lab", "Inside the lantern room at the top of the white lighthouse at sunset, warm colourful city visible through "
    "the big windows. " + AK + ". He stands on the left with fingertips pressed together, scheming, next to a huge brass and iron "
    "colour-eraser machine with three empty tall glass tanks and a big lens pointing at the city. Blueprints pinned to the wall. "
    "Cold white light from the room against the warm sunset outside.", A))
P.append(("g4_salter", "Extreme dramatic close-up, low angle. " + AK + ". His white porcelain hands grip a heavy iron lever handle "
    "and pull it down hard; sparks burst from the switch box, hard white light rakes across his face. His black eyes narrowed with "
    "contempt. The head is in the upper middle of the frame. His face is a perfectly smooth round porcelain surface with NO mouth, "
    "no beak, no chin spike and no thorns; his arms and shoulders are smooth with no spikes or protrusions.", A))
P.append(("g6_katran_eriyor", GRI + ". A dark night street. " + KATRAN + ". He stands under a street lamp whose light has turned "
    "harsh, blinding white; where the light touches him he is melting, his raised arm dripping away in long strands, puddles of tar "
    "at his feet. He recoils in pain. Horror noir lighting.", K))
P.append(("g7_damla", GRI + " except one thing: a small glowing rainbow-coloured water drop in a rain puddle. Wet cobbled alley at "
    "night. " + KATRAN + ". He crouches over the puddle and reaches toward the coloured drop, its light reflecting in his eyes and "
    "on the wet stones. Hope in the dark. Katran in the centre, the drop in the lower middle.", K))
P.append(("g8_yola_cik", GRI + ". A rooftop edge at night above a huge city that runs down to the sea, clouds heavy. " + KATRAN +
    ", seen from behind and slightly to the side, stands on the roof ledge in the left-centre of the frame and looks toward the "
    "white lighthouse far away on the right, whose cold beam cuts through the sky. A long journey ahead.", K))
P.append(("a2_metro", GRI + " except ONE clearly visible glowing rainbow-coloured water drop (red, yellow, green, blue bands, glowing softly, about the size of Katran's hand) lying on the wet platform floor in the lower right, its coloured light reflected in the puddle; it must be the only coloured thing and easy to see. An abandoned underground metro "
    "station, dripping water, cracked tiles, a caged lamp, rails disappearing into a dark tunnel. " + KATRAN + ". He climbs out of an "
    "open manhole in the floor, looking at the coloured drop. Damp, eerie.", K))
P.append(("a3_dokum", GRI + " except one small glowing rainbow water drop on a railing. A vast foundry hall: a huge ladle pours "
    "molten metal that glows blinding WHITE, steam and sparks, chains and iron beams. " + KATRAN + ". He hides behind a rusted pillar "
    "on a catwalk in the foreground-left, half in shadow, watching the deadly white glow.", K))
P.append(("a4_firtina", GRI + " except one small glowing rainbow water drop hanging at a gutter. A harbour at night in a violent "
    "storm: slanting rain, white lightning, crashing waves over a pier, cranes and shipping containers. " + KATRAN + ". He stands "
    "low and braced on a wet rooftop in the left-centre, rain hammering him. Far right the white lighthouse beam slices the rain.", K))
P.append(("a5_fener", GRI + ". Low-angle shot from the rocks: the tall white lighthouse looms over the frame in a storm, waves "
    "exploding on the rocks, its beam sweeping out to the right. Its iron door at the base stands open on a spiral staircase. "
    "High at the top behind the lantern glass, the small pale figure of Ak watches. " + KATRAN + ", small, seen from behind in the "
    "lower left, faces the door.", KA))
P.append(("b1_boss", GRI + " except the three tall glass tanks of the machine, which swirl with stolen colour (glowing red, green, "
    "blue liquid light). The lighthouse lantern room. " + AK + ". He stands on top of the giant colour-eraser machine in the "
    "upper middle, arms spread, the machine's lens throwing a blinding white beam to the right. " + KATRAN + ". In the lower-left "
    "foreground he faces him, tense, holding a glowing rainbow drop ready to throw. Boss confrontation.", KA))
P.append(("b2_patlama", "The lighthouse lantern room at the moment of the explosion: the three glass tanks of the machine burst "
    "and torrents of liquid colour (every colour) explode out and spiral up through the room and out of the windows, glass shards "
    "flying. " + AK + ", knocked off his feet on the left, colour splashed on his white porcelain. " + KATRAN + ", lower right, "
    "shields his eyes, colour splashing over him. The only fully colourful explosion in the whole story; around it the room is still gray.", KA))
P.append(("s2_renkler_dondu", "Morning, FULL WARM COLOUR returned: the same old city street of the first panel in fresh morning "
    "light, flowers, warm brick, a faint rainbow over the sea and the white lighthouse in the distance. On a bench in the lower "
    "middle sit " + KATRAN + " and " + AK + " side by side, small in the frame; Ak holds one small red flower and looks at it. "
    "Quiet, warm ending.", KA + ["g1_renkli_sehir.png"]))
P.append(("b1_damla", GRI + " except one glowing rainbow-coloured water drop. TALL PORTRAIT close-up: " + KATRAN +
    ". Only his long thin dripping tar hand fills the frame from below, palm up, holding one glowing rainbow drop (red, yellow, green, "
    "blue bands) that lights his wet black fingers with colour; behind it out of focus the dark iron floor of the lighthouse lantern "
    "room and cold white light. The drop sits in the upper-middle third. Determined, quiet moment before the throw", K))
P.append(("e1_tahliye", GRI + " except a few small glowing rainbow-coloured drops. An old brick storm-drain tunnel under the city "
    "with two dark arches; rain water pours through an iron grate in the ceiling in a shaft of light, and with it a few coloured "
    "drops fall and slip into the dark. No characters.", []))
P.append(("e2_kapilar", GRI + ". The end of a brick tunnel: three identical arched iron doors side by side under three caged "
    "lamps that throw white cones of light on the wet floor. " + KATRAN + ", seen from behind in the lower centre, stands in the "
    "shadow between the cones, deciding. Mysterious.", K))
P.append(("e3_buhar", GRI + ". A deep vertical steam shaft of brick and pipes: hot white steam billows up from the bottom, frost "
    "and icicles hang from a cold pipe at the top. " + KATRAN + " in the middle is half dissolved into a dark smoky gas form with "
    "two glowing eyes, floating up on the steam.", K))
P.append(("e4_kale", GRI + " except a thin rainbow glow leaking from the gaps of a door. An ancient underground fortress wall of "
    "massive stone blocks with a huge round-arched iron-banded door sealed by three round metal seals. " + KATRAN + ", small in the "
    "lower left, looks up at it.", K))

if __name__ == "__main__":
    for ad, b, m, r in SHEET:
        is_(ad, b, m, r)
    for ad, m, r in P:
        is_(ad, "1024x1536 PORTRAIT story panel" if ad == "b1_damla" else "1536x1024 landscape story panel", "It is one story panel for the game 'Katran'. " + m + ". Compose with the main "
            "subject inside the central 70% of the frame (the edges may be cropped by the layout).", r)
    print(len(SHEET), "sheet,", len(P), "panel")
