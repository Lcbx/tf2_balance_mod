"""Curated changes and corrections to the Wiki loadout tooltip snapshot.

Each added line is (positive, negative, or neutral, description). Removed
substrings identify original tooltip lines, retaining their original color.
"""

# Class entries contain the name, slot, and Wiki page for each guide card.
CLASSES = [
    ("scout", "Scout", "01", [
        ("Baby Face's Blaster", "Primary", "Baby_Face%27s_Blaster"),
        ("Shortstop", "Primary", "Shortstop"),
        ("Pretty Boy's Pocket Pistol", "Secondary", "Pretty_Boy%27s_Pocket_Pistol"),
    ]),
    ("soldier", "Soldier", "02", [
        ("Righteous Bison", "Secondary", "Righteous_Bison"),
        ("B.A.S.E. Jumper", "Secondary", "B.A.S.E._Jumper"),
    ]),
    ("pyro", "Pyro", "03", [
        ("Base health", "Class", "Pyro"),
        ("Phlogistinator", "Primary", "Phlogistinator"),
        ("Fire Axe", "Melee", "Fire_Axe"),
        ("Scorch Shot", "Secondary", "Scorch_Shot"),
        ("Homewrecker & Maul", "Melee", "Homewrecker"),
        ("Sharpened Volcano Fragment", "Melee", "Sharpened_Volcano_Fragment"),
    ]),
    ("demoman", "Demoman", "04", [
        ("Bootlegger & Ali Baba's Wee Booties", "Primary", "Bootlegger"),
        ("Loch-n-Load", "Primary", "Loch-n-Load"),
        ("B.A.S.E. Jumper", "Primary", "B.A.S.E._Jumper"),
        ("Eyelander & reskins", "Melee", "Eyelander"),
        ("Ullapool Caber", "Melee", "Ullapool_Caber"),
    ]),
    ("heavy", "Heavy", "05", [
        ("Base movement speed", "Class", "Heavy"),
        ("Dalokohs Bar & Fishcake", "Secondary", "Dalokohs_Bar"),
        ("Buffalo Steak Sandvich", "Secondary", "Buffalo_Steak_Sandvich"),
        ("Gloves of Running Urgently & reskins", "Melee", "Gloves_of_Running_Urgently"),
        ("Eviction Notice", "Melee", "Eviction_Notice"),
    ]),
    ("engineer", "Engineer", "06", [
        ("Pomson 6000", "Primary", "Pomson_6000"),
        ("Wrangler & reskins", "Secondary", "Wrangler"),
        ("Short Circuit", "Secondary", "Short_Circuit"),
        ("Southern Hospitality", "Melee", "Southern_Hospitality"),
    ]),
    ("medic", "Medic", "07", [
        ("Crusader's Crossbow", "Primary", "Crusader%27s_Crossbow"),
        ("Syringe guns", "Primary", "Syringe_Gun"),
        ("Vita-Saw", "Melee", "Vita-Saw"),
        ("Vaccinator", "Secondary", "Vaccinator"),
    ]),
    ("sniper", "Sniper", "08", [
        ("Sniper rifles", "Primary", "Sniper_Rifle"),
        ("Huntsman", "Primary", "Huntsman"),
        ("Cleaner's Carbine", "Secondary", "Cleaner%27s_Carbine"),
        ("Jarate & reskins", "Secondary", "Jarate"),
        ("Razorback", "Secondary", "Razorback"),
        ("Darwin's Danger Shield", "Secondary", "Darwin%27s_Danger_Shield"),
        ("Cozy Camper", "Secondary", "Cozy_Camper"),
        ("Tribalman's Shiv", "Melee", "Tribalman%27s_Shiv"),
    ]),
    ("spy", "Spy", "09", [
        ("Knives", "Melee", "Knife"),
        ("Sappers", "Building", "Sapper"),
        ("Ambassador", "Primary", "Ambassador"),
        ("Diamondback", "Primary", "Diamondback"),
        ("Enforcer", "Primary", "Enforcer"),
        ("Your Eternal Reward & Wanga Prick", "Melee", "Your_Eternal_Reward"),
        ("Red-Tape Recorder", "Building", "Red-Tape_Recorder"),
        ("Invisibility Watch", "PDA", "Invis_Watch"),
        ("Dead Ringer", "PDA", "Dead_Ringer"),
    ]),
]


REMOVED = {
    'Baby_Face%27s_Blaster': ['10% slower move speed', 'Boost reduced on air jumps'],
    'Shortstop': ['Increase in push force'],
    'Short_Circuit': ['Costs 65 metal per energy ball'],
    'Pretty_Boy%27s_Pocket_Pistol': ['15% faster firing speed'],
    'Phlogistinator': ['No airblast'],
    'Homewrecker': ['Damage removes Sappers'],
    'Bootlegger': ['10% faster move speed'],
    'Loch-n-Load': ['20% damage vs buildings', '25% clip size', '25% explosion radius'],
    'Buffalo_Steak_Sandvich': ['20% damage vulnerability'],
    'Gloves_of_Running_Urgently': ['Maximum health is drained'],
    'Eviction_Notice': ['Maximum health is drained'],
    'Pomson_6000': ['Victim loses up to', 'Requires reloading'],
    'Southern_Hospitality': ['20% fire damage vulnerability'],
    'Vita-Saw': ['Collect the organs', 'percentage of your ÜberCharge'],
    'Vaccinator': ['67% ÜberCharge rate'],
    'Cleaner%27s_Carbine': ['Secondary fire when charged', 'Dealing damage fills'],
    'Darwin%27s_Danger_Shield': ['fire damage resistance', 'Immune to the effects of afterburn'],
    'Cozy_Camper': ['No flinching'],
    'Ambassador': ['Critical damage is affected by range'],
    'Diamondback': ['Gives one guaranteed critical'],
    'Enforcer': ['Attacks pierce damage resistance'],
    'Your_Eternal_Reward': ['33% cloak drain rate'],
    'Red-Tape_Recorder': ['Reverses enemy building construction'],
    'Ullapool_Caber': ['This weapon deploys 100% slower'],
}

# Split compound tooltip lines where only part of the original effect changed.
VANILLA_OVERRIDES = {
    'Short_Circuit': [
        ('positive', 'Alt-Fire: Launches a projectile-consuming energy ball.'),
        ('negative', 'Costs 65 metal per energy ball.'),
        ('positive', 'No reload necessary'),
        ('negative', 'No random critical hits'),
        ('negative', 'Per Shot: -5 ammo'),
        ('negative', 'Uses metal for ammo'),
    ],
    'Baby_Face%27s_Blaster': [
        ('positive', 'On Hit: Builds Boost'),
        ('positive', 'Run speed increased with Boost'),
        ('negative', '-34% clip size'),
        ('negative', '10% slower move speed on wearer'),
        ('negative', 'Boost reduced on air jumps'),
        ('negative', 'Boost reduced when hit'),
    ],
    'Shortstop': [
        ('neutral', 'When weapon is active:'),
        ('negative', 'Increase in push force taken from damage and airblast'),
        ('neutral', 'Holds a 4-shot clip and reloads its entire clip at once.'),
        ('neutral', 'Alt-Fire to shove an opponent.'),
    ],
    'Phlogistinator': [
        ('positive', "Build Mmmph by dealing damage; taunt at full Mmmph for critical hits."),
        ('positive', 'Invulnerable while Mmmph taunting.'),
        ('negative', 'No random critical hits'),
        ('negative', 'No airblast'),
    ],
    'Pomson_6000': [
        ('positive', 'Does not require ammo'),
        ('positive', 'Projectile cannot be deflected'),
        ('positive', 'On Hit: Victim loses up to 10% Medigun charge'),
        ('positive', 'On Hit: Victim loses up to 20% cloak'),
        ('negative', 'Deals only 20% damage to buildings'),
        ('negative', 'Requires reloading'),
    ],
    'Scorch_Shot': [
        ('positive', '100% mini-crits vs burning players'),
        ('positive', 'Flare knocks back target on hit'),
        ('positive', 'Flare explodes when it hits the ground'),
        ('positive', 'Increased knockback on burning players'),
        ('negative', '-35% self damage force'),
        ('negative', '-35% damage penalty'),
        ('neutral', 'This weapon reloads automatically when not active.'),
    ],
    'Eyelander': [
        ('positive', 'This weapon has a large melee range'),
        ('negative', 'Deploys and holsters slower'),
        ('negative', 'No random critical hits'),
        ('negative', '-25 max health on wearer'),
        ('positive', 'Gives increased speed and health with every head you take.'),
    ],
    'Vita-Saw': [
        ('positive', 'Collect the organs of people you hit'),
        ('positive', 'A percentage of your ÜberCharge is retained on death based on organs harvested, up to 60%.'),
        ('negative', '-10 max health on wearer'),
    ],
    # This entry covers both the stock Sapper and the Red-Tape Recorder.
    'Sapper': [],
}
REMOVED['Scorch_Shot'] = ['Flare knocks back target on hit', 'Increased knockback on burning players']
REMOVED['Eyelander'] = ['Deploys and holsters slower']

# Descriptions on class-wide entries apply to the group, not just the pictured
# stock weapon. The displayed stats are also used by search.
ADDED = {
    "Baby Face's Blaster": [('negative', 'Double jumping is disabled.')],
    'Shortstop': [('positive', '+30% reload speed')],
    "Pretty Boy's Pocket Pistol": [],
    'Righteous Bison': [('positive', '+70% projectile speed')],
    'B.A.S.E. Jumper': [('positive', '+10% movement speed while equipped')],
    'Base health': [('positive', '+25 base health: 200 HP')],
    'Phlogistinator': [('negative', 'Airblast costs 30% of current Mmmph and +200% ammo.')],
    'Fire Axe': [('positive', '+15% jump height while equipped'), ('positive', '+50% primary reserve ammo while equipped')],
    'Scorch Shot': [('negative', '-30% explosion radius')],
    'Homewrecker & Maul': [('positive', 'While active: 50% less damage and 40% less knockback from Sentries.'), ('negative', '-30% primary reserve ammo')],
    'Sharpened Volcano Fragment': [('positive', 'Missing health increases direct melee damage up to +50%.'), ('positive', 'While held, gain +10% / +25% / +30% / +40% movement speed below 80% / 60% / 40% / 20% health.')],
    "Bootlegger & Ali Baba's Wee Booties": [('positive', '+10% melee damage')],
    'Loch-n-Load': [('negative', '-35% explosion radius'), ('negative', '-20% reload speed')],
    'Eyelander & reskins': [('negative', '-5% movement speed while active')],
    'Ullapool Caber': [('positive', 'Explosive direct hits deal base damage equal to current health, minimum 100.'), ('positive', 'Non-Caber kills recharge the explosion.'), ('neutral', 'Splash and self-damage remain; the direct target takes no bonus explosion damage.')],
    'Base movement speed': [('positive', 'Base movement speed increased from 230 to 240 Hammer units per second.')],
    'Dalokohs Bar & Fishcake': [('positive', 'Eating time is halved.')],
    'Buffalo Steak Sandvich': [],
    'Gloves of Running Urgently & reskins': [('negative', 'Marked-for-Death while active and briefly after holstering.')],
    'Eviction Notice': [('negative', 'Marked-for-Death while active and briefly after holstering.')],
    'Pomson 6000': [('negative', '10% slower firing speed'), ('negative', 'No random critical hits')],
    'Wrangler & reskins': [('negative', 'Lose 8 health per second while active, stopping at 1 HP.')],
    'Short Circuit': [('negative', 'Costs 120 metal per energy ball.')],
    'Southern Hospitality': [('positive', 'On hit: Knocks enemies away.'), ('negative', '-10 max health')],
    "Crusader's Crossbow": [('negative', '+35% deploy time')],
    'Syringe guns': [('positive', 'Automatically reload after 1.3 seconds holstered.'), ('neutral', 'Applies to all syringe guns; their individual stats still apply.')],
    'Vita-Saw': [('positive', 'Spawn with 40% ÜberCharge.'), ('negative', "Replacing the Vita-Saw with another melee weapon empties the Medigun's charge.")],
    'Vaccinator': [],
    'Sniper rifles': [('negative', '-25% damage'), ('negative', '14 maximum reserve ammo'), ('positive', '+25% firing rate and +25% base charge rate'), ('negative', 'Shots leave tracers.'), ('neutral', 'Applies to sniper rifles; their individual stats still apply.')],
    'Huntsman': [('positive', '+15% arrow speed'), ('negative', '9 maximum arrows'), ('negative', 'Full crits become mini-crits except during Kritzkrieg.')],
    "Cleaner's Carbine": [('positive', 'Mini-crits become full crits.')],
    'Jarate & reskins': [('negative', '-5% movement speed while equipped')],
    'Razorback': [('negative', '-40 maximum health (85 base HP)')],
    "Darwin's Danger Shield": [('positive', 'No flinching when aiming and fully charged')],
    'Cozy Camper': [],
    "Tribalman's Shiv": [('positive', 'On hit: Knocks enemies away.')],
    'Ambassador': [],
    'Diamondback': [('positive', 'Restore 10 HP on eligible hits and 50 HP on kills, capped at maximum health.'), ('negative', '6 base reserve ammo')],
    'Enforcer': [('positive', 'Marks enemies for death on hit.'), ('negative', 'Clip size is 2 and reserve ammo is 3.')],
    'Knives': [('negative', '-5% movement speed while active, unless disguised or cloaked.'), ('neutral', 'Applies to all knives; their individual stats still apply.')],
    'Your Eternal Reward & Wanga Prick': [],
    'Sappers': [ ('positive', 'Holding a sapper while disguised lets you walk at base movement speed.'), ('neutral', 'Applies to all Sappers. The Red-Tape Recorder is listed separately below.')],
    'Red-Tape Recorder': [('positive', 'Disables buildings for up to 20 seconds; takes an extra Wrench swing to remove.'), ('neutral', 'Does not damage or downgrade buildings.')],
    'Invisibility Watch': [('positive', '+20% movement speed while cloaked')],
    'Dead Ringer': [('negative', 'Deploy time increased, 0.8 seconds before feign death is active.')],
}

# Match an added stat by a distinctive fragment and place it after the original.
REPLACEMENTS = {
    'Short_Circuit': {'Costs 65 metal per energy ball.': 'metal per energy ball'},
    'Loch-n-Load': {'-25% explosion radius': 'explosion radius'},
}

# Search synonyms that do not repeat the displayed descriptions.
SEARCH_ALIASES = {
    'Scorch Shot': 'blast radius direct hit',
    'Loch-n-Load': 'blast radius',
    'Diamondback': 'heal healing',
}

# Flavor text is not a weapon stat. Keep neutral descriptions of mechanics.
IGNORE_NEUTRAL = {
    'Bootlegger': ['Amaze your friends'],
    'Shortstop': ['When weapon is active:'],
    'Pretty_Boy%27s_Pocket_Pistol': ['When weapon is active:'],
    'Sharpened_Volcano_Fragment': ['Improves upon Mother Nature'],
    'Ullapool_Caber': ['High-yield Scottish'],
}
