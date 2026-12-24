"""Writes assets/config/campaign.json: 4 regions x (10 battles + champion).

The JSON is the source of truth at runtime; tweak it by hand or re-run this.
Run from the project root: python3 tool/generate_levels.py
"""
import json

def enemy(id, name, sprite, hp, speed, react, interval, aim, flight, err, dodge,
          dmg, scale=1.0, shield=0.0, var=0.0, boss=False, patterns=("lob",), dodge_cd=3.0):
    return dict(id=id, name=name, sprite=sprite, maxHealth=hp, moveSpeed=speed,
                reactionTime=react, throwInterval=interval, aimTime=aim,
                flightTime=flight, accuracyError=err, dodgeChance=dodge,
                dodgeCooldown=dodge_cd, damage=dmg, scale=scale, shieldChance=shield,
                powerVariance=var, isBoss=boss, patterns=list(patterns))

ENEMIES = [
    enemy("cub", "Snow Cub", "cub", 40, 60, 1.5, 2.6, 0.95, 1.65, 150, 0.06, 9, 0.88),
    enemy("cub_big", "Big Cub", "cub", 60, 50, 1.4, 2.4, 0.95, 1.6, 120, 0.05, 11, 1.02),
    enemy("fox", "Frost Fox", "fox", 45, 170, 0.95, 2.0, 0.75, 1.4, 105, 0.32, 10, 0.95, var=0.08),
    enemy("fox_scout", "Fox Scout", "fox", 38, 210, 0.8, 1.9, 0.7, 1.3, 95, 0.42, 9, 0.86, var=0.1),
    enemy("penguin", "Penguin Pal", "penguin", 70, 75, 1.05, 2.0, 0.75, 1.35, 85, 0.08, 11, 0.92, shield=0.34, var=0.1),
    enemy("penguin_chill", "Chilly Penguin", "penguin", 60, 85, 1.0, 2.1, 0.8, 1.35, 80, 0.1, 9, 0.88, shield=0.25, var=0.1, patterns=("chill",)),
    enemy("goon", "Ice Goon", "goon", 90, 95, 0.85, 1.8, 0.7, 1.25, 70, 0.2, 13, 1.05, shield=0.1, var=0.18),
    enemy("goon_captain", "Goon Captain", "goon", 110, 110, 0.8, 1.8, 0.75, 1.2, 60, 0.25, 13, 1.12, shield=0.12, var=0.2, patterns=("lob", "volley")),
    enemy("boss_cub", "Bruno Big-Hug", "boss_cub", 190, 60, 1.2, 1.9, 1.1, 1.55, 90, 0.0, 12, 1.45, boss=True, patterns=("lob", "volley")),
    enemy("boss_fox", "Duchess Fern", "boss_fox", 230, 170, 0.9, 1.7, 0.95, 1.35, 70, 0.22, 12, 1.35, var=0.1, boss=True, patterns=("lob", "volley", "rain")),
    enemy("boss_penguin", "Captain Waddle", "boss_penguin", 290, 80, 0.9, 1.7, 1.0, 1.35, 60, 0.0, 13, 1.45, shield=0.2, var=0.1, boss=True, patterns=("chill", "volley", "rain")),
    enemy("boss_goon", "King Frostbeard", "boss_goon", 380, 95, 0.8, 1.55, 1.0, 1.25, 50, 0.08, 14, 1.55, shield=0.1, var=0.15, boss=True, patterns=("lob", "volley", "rain", "chill")),
]

def e(type, x, elevation=0):
    d = dict(type=type, x=x)
    if elevation: d["elevation"] = elevation
    return d

def o(type, x): return dict(type=type, x=x)

# name, enemies, objects. Difficulty curves are applied per region below.
VILLAGE = [
    ("First Snowball", [e("cub", 1020)], [o("snowman", 1330)]),
    ("Over the Snow Pile", [e("cub", 1080)], [o("snowPile", 700)]),
    ("Two Little Cubs", [e("cub", 960), e("cub", 1260)], []),
    ("Garden Fence", [e("cub", 1000), e("cub", 1300)], [o("fence", 720)]),
    ("Snowman Square", [e("cub", 960), e("cub_big", 1240)], [o("snowman", 680)]),
    ("Cub Club", [e("cub", 920), e("cub", 1120), e("cub", 1340)], []),
    ("Bakery Lane", [e("cub_big", 1000), e("cub_big", 1300)], [o("crate", 720), o("snowman", 1440)]),
    ("Frosty Market", [e("cub", 940), e("cub_big", 1160), e("cub", 1370)], [o("crate", 690)]),
    ("Clock Tower Corner", [e("cub_big", 960), e("cub", 1160), e("cub_big", 1360)], [o("fence", 700)]),
    ("Village Showdown", [e("cub_big", 940), e("cub_big", 1160), e("cub_big", 1380)], [o("snowPile", 560), o("snowman", 730)]),
    ("Champion: Bruno Big-Hug", [e("boss_cub", 1220)], [o("snowPile", 680)]),
]
FOREST = [
    ("Foxy Footprints", [e("fox", 1060)], [o("stump", 700)]),
    ("Pine Path", [e("fox", 980), e("cub_big", 1300)], [o("stump", 720)]),
    ("Frozen Pond", [e("fox", 980), e("fox", 1320)], []),
    ("Wooden Bridge", [e("fox_scout", 960), e("fox", 1280)], [o("fence", 700)]),
    ("Quick Paws", [e("fox_scout", 940), e("fox_scout", 1180), e("cub_big", 1420)], [o("snowPile", 690)]),
    ("Whispering Pines", [e("fox", 960), e("fox", 1190), e("fox_scout", 1420)], [o("stump", 580), o("stump", 730)]),
    ("Owl Hollow", [e("fox", 980), e("fox_scout", 1210), e("fox", 1440)], [o("iceBlock", 710)]),
    ("Den Defenders", [e("cub_big", 920), e("fox", 1140), e("fox", 1400)], [o("fence", 720), o("snowman", 1540)]),
    ("Moonlit Clearing", [e("fox_scout", 940), e("fox", 1140), e("fox_scout", 1340)], [o("stump", 700)]),
    ("Forest Showdown", [e("fox", 920), e("fox_scout", 1100), e("fox", 1290), e("fox_scout", 1480)], [o("snowPile", 560), o("stump", 730)]),
    ("Champion: Duchess Fern", [e("boss_fox", 1240)], [o("stump", 690)]),
]
BAY = [
    ("Slippy Shore", [e("penguin", 1040), e("fox", 1360)], [o("iceBlock", 710)]),
    ("Igloo Row", [e("penguin", 980), e("penguin", 1300)], [o("igloo", 720)]),
    ("Ice Platform", [e("penguin", 960), e("penguin", 1300, 110)], [o("snowPile", 700)]),
    ("Chilly Welcome", [e("penguin_chill", 980), e("penguin", 1320)], [o("iceBlock", 700)]),
    ("Fish Market", [e("penguin", 940), e("penguin_chill", 1170), e("penguin", 1420)], [o("crate", 720)]),
    ("High and Low", [e("penguin", 940), e("penguin", 1200, 110), e("fox_scout", 1460)], [o("iceBlock", 690)]),
    ("Waddle Wall", [e("penguin", 920), e("penguin", 1120), e("penguin", 1330)], [o("iceBlock", 560), o("igloo", 730)]),
    ("Lighthouse Point", [e("penguin_chill", 960), e("penguin", 1210, 120), e("penguin_chill", 1480)], [o("snowPile", 700), o("snowman", 1600)]),
    ("Iceberg Alley", [e("penguin", 930), e("penguin_chill", 1130, 100), e("penguin", 1340), e("fox", 1540)], [o("iceBlock", 700)]),
    ("Bay Showdown", [e("penguin", 920), e("penguin_chill", 1110), e("penguin", 1320, 110), e("penguin_chill", 1540)], [o("igloo", 720)]),
    ("Champion: Captain Waddle", [e("boss_penguin", 1260)], [o("iceBlock", 690)]),
]
CASTLE = [
    ("The Ice Gate", [e("goon", 1080), e("penguin", 1400)], [o("iceBlock", 710)]),
    ("Frozen Courtyard", [e("goon", 980), e("goon", 1340)], [o("crate", 700)]),
    ("Tower Guards", [e("goon", 960), e("goon", 1290, 120)], [o("iceBlock", 720)]),
    ("Royal Kitchen", [e("goon", 960), e("penguin_chill", 1190), e("goon", 1440)], [o("crate", 560), o("crate", 720)]),
    ("Hall of Mirrors", [e("goon", 940), e("fox_scout", 1150), e("goon", 1400)], [o("iceBlock", 700)]),
    ("Captain on Duty", [e("goon", 960), e("goon_captain", 1300)], [o("fence", 720), o("snowman", 1580)]),
    ("Crystal Balcony", [e("goon", 930), e("goon", 1160, 120), e("goon", 1440)], [o("iceBlock", 700)]),
    ("Winter Library", [e("goon_captain", 960), e("penguin_chill", 1180), e("goon", 1440)], [o("snowPile", 560), o("iceBlock", 720)]),
    ("Throne Stairs", [e("goon", 920), e("goon_captain", 1130, 110), e("goon", 1330), e("fox", 1540)], [o("iceBlock", 700)]),
    ("Castle Showdown", [e("goon", 920), e("goon", 1110), e("goon_captain", 1330, 110), e("goon", 1560)], [o("snowPile", 560), o("iceBlock", 720)]),
    ("Champion: King Frostbeard", [e("boss_goon", 1280)], [o("iceBlock", 690)]),
]
REGIONS = [
    dict(id="village", name="Snowy Village", team="Snow Cubs", championName="Bruno Big-Hug",
         description="Cosy cottages and cuddly cubs. A perfect place to learn!",
         levels=VILLAGE, width=1560, reaction=(1.35, 1.0), accuracy=(1.4, 1.0), attackers=(1, 1), coins=(25, 45), star=(0.4, 0.4)),
    dict(id="forest", name="Frozen Forest", team="Frost Foxes", championName="Duchess Fern",
         description="Quick foxes dash between the tall snowy pines.",
         levels=FOREST, width=1640, reaction=(1.15, 0.95), accuracy=(1.2, 0.95), attackers=(1, 2), coins=(40, 65), star=(0.45, 0.42)),
    dict(id="bay", name="Penguin Bay", team="Penguin Pals", championName="Captain Waddle",
         description="Penguins block, chill and throw from icy platforms.",
         levels=BAY, width=1720, reaction=(1.1, 0.9), accuracy=(1.1, 0.9), attackers=(2, 2), coins=(55, 85), star=(0.45, 0.45)),
    dict(id="castle", name="Ice Castle", team="Ice Goons", championName="King Frostbeard",
         description="The grand finale in a sparkling castle of ice.",
         levels=CASTLE, width=1760, reaction=(1.05, 0.85), accuracy=(1.0, 0.85), attackers=(2, 3), coins=(75, 120), star=(0.5, 0.48)),
]
UNLOCKS = {("village", 5): "aurora", ("forest", 4): "iceDragon", ("bay", 4): "icicleStorm"}

def lerp(pair, t): return round(pair[0] + (pair[1] - pair[0]) * t, 3)

out = []
for w, r in enumerate(REGIONS, 1):
    levels = []
    for i, (name, enemies, objects) in enumerate(r["levels"], 1):
        t = min(1, (i - 1) / 9)
        champion = i == 11
        level = dict(
            id=f"w{w}_boss" if champion else f"w{w}_l{i:02d}", regionId=r["id"], index=i, name=name,
            background=r["id"], worldWidth=r["width"], playerStartX=240, enemies=enemies, objects=objects,
            enemyHealthScale=1.0 if champion else round(0.9 + 0.2 * t, 3),
            enemyThrowSpeedScale=round(0.94 + 0.1 * t, 3),
            enemyReactionScale=lerp(r["reaction"], t), enemyAccuracyScale=lerp(r["accuracy"], t),
            maxAttackers=r["attackers"][0] if t < 0.5 else r["attackers"][1],
            victory="defeatChampion" if champion else "defeatAll",
            objective=(f"Out-throw {r['championName']}!" if champion else
                       "Bonk the other team!" if len(enemies) > 1 else "Bonk your opponent!"),
            coinReward=round(lerp(r["coins"], t)) + (40 if champion else 0),
            stars=dict(healthFraction=r["star"][0], accuracy=r["star"][1]), isChampion=champion)
        if (r["id"], i) in UNLOCKS: level["unlocksSpecial"] = UNLOCKS[(r["id"], i)]
        if w == 1 and i == 1:
            level["tutorial"] = True
            level["allowedItems"] = []
        levels.append(level)
    out.append({k: r[k] for k in ("id", "name", "team", "championName", "description")} | dict(background=r["id"], levels=levels))

with open("assets/config/campaign.json", "w") as f:
    json.dump(dict(version=1, enemies=ENEMIES, regions=out), f, indent=1)
print(sum(len(r["levels"]) for r in out), "levels")
