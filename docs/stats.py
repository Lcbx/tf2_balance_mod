"""Ordered guide data. Each attribute is (kind, text, status).

Cards and their attributes appear on the page in exactly the order listed.
Kind and status control styling.
Attributes are grouped by kind in that order, with changed entries first.
The optional aliases field supplies search terms not shown on the page.
"""

from enum import Enum


class Kind(Enum):
    POSITIVE = 'positive'
    NEGATIVE = 'negative'
    NEUTRAL = 'neutral'


class Status(Enum):
    UNCHANGED = 'unchanged'
    ADDED = 'added'
    REMOVED = 'removed'


# Card: (name, slot, Wiki slug, search aliases, attributes)
panic_attack = ('Panic Attack', 'Secondary', 'Panic_Attack', '', [
    (Kind.POSITIVE, '+50% bullets per shot', Status.UNCHANGED),
    (Kind.POSITIVE, '50% faster deploy time', Status.UNCHANGED),
    (Kind.NEGATIVE, 'Successive shots become less accurate', Status.REMOVED),
    (Kind.NEGATIVE, '10% less accurate', Status.ADDED),
    (Kind.NEGATIVE, '-20% damage penalty', Status.UNCHANGED),
    (Kind.NEUTRAL, 'Fires a wide, fixed shot pattern', Status.UNCHANGED),
])
# Class: (id, label, number, cards)
CLASSES = [
    ('scout', 'Scout', '01', [
        ("Baby Face's Blaster", 'Primary', 'Baby_Face%27s_Blaster', '', [
            (Kind.POSITIVE, 'On Hit: Builds Boost', Status.UNCHANGED),
            (Kind.POSITIVE, 'Run speed increased with Boost', Status.UNCHANGED),
            (Kind.NEGATIVE, '10% slower move speed on wearer', Status.REMOVED),
            (Kind.NEGATIVE, 'Boost reduced on air jumps', Status.REMOVED),
            (Kind.NEGATIVE, 'Double jumping is disabled', Status.ADDED),
            (Kind.NEGATIVE, '-34% clip size', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Boost reduced when hit', Status.UNCHANGED),
        ]),
        ('Back Scatter', 'Primary', 'Back_Scatter', '', [
            (Kind.POSITIVE, 'Mini-crits targets from behind at close range', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% less accurate', Status.REMOVED),
            (Kind.NEGATIVE, '-34% clip size', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
        ]),
        ('Candy Cane', 'Melee', 'Candy_Cane', '', [
            (Kind.POSITIVE, 'On Kill: A small health pack is dropped', Status.UNCHANGED),
            (Kind.NEGATIVE, '25% explosive damage vulnerability on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-7% movement speed while equipped', Status.ADDED),
        ]),
        ("Fan O'War", 'Melee', 'Fan_O%27War', '', [
            (Kind.POSITIVE, 'This weapon has a large melee range', Status.ADDED),
            (Kind.POSITIVE, 'Mini-crits become critical hits', Status.UNCHANGED),
            (Kind.POSITIVE, 'On Hit: Marks one target for death', Status.UNCHANGED),
            (Kind.NEGATIVE, '30% slower swing speed', Status.ADDED),
            (Kind.NEGATIVE, '-75% damage penalty', Status.UNCHANGED),
        ]),
        ('Mad Milk & reskins', 'Secondary', 'Mad_Milk', 'mutated milk', [
            (Kind.POSITIVE, 'Damage dealt to coated enemies restores health', Status.UNCHANGED),
            (Kind.POSITIVE, 'Can be used to extinguish teammates', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Does not refill at resupply cabinets', Status.ADDED),
            (Kind.NEUTRAL, 'Recharges over time', Status.UNCHANGED),
        ]),
        ("Pretty Boy's Pocket Pistol", 'Secondary', 'Pretty_Boy%27s_Pocket_Pistol', '', [
            (Kind.POSITIVE, '+15% faster firing speed', Status.REMOVED),
            (Kind.POSITIVE, 'On Hit: Gain up to +3 health', Status.UNCHANGED),
            (Kind.NEGATIVE, '-25% clip size', Status.REMOVED),
            (Kind.NEGATIVE, '-42% clip size', Status.ADDED),
        ]),
        ('Sandman', 'Melee', 'Sandman', '', [
            (Kind.POSITIVE, 'On Ball Hit: Marks one target for death', Status.ADDED),
            (Kind.POSITIVE, 'Alt-Fire: Launches a ball', Status.UNCHANGED),
            (Kind.NEGATIVE, '-15 max health on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-50% damage penalty', Status.ADDED),
            (Kind.NEGATIVE, '30% slower swing speed', Status.ADDED),
        ]),
        ('Shortstop', 'Primary', 'Shortstop', '', [
            (Kind.POSITIVE, '+30% reload speed', Status.ADDED),
            (Kind.NEGATIVE, 'Increase in push force taken from damage and airblast', Status.REMOVED),
            (Kind.NEUTRAL, 'Holds a 4-shot clip and reloads its entire clip at once', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Alt-Fire to shove an opponent', Status.UNCHANGED),
        ]),
        ('Sun-on-a-Stick', 'Melee', 'Sun-on-a-Stick', '', [
            (Kind.POSITIVE, 'Every third enemy hit ignites the victim', Status.ADDED),
            (Kind.POSITIVE, '100% critical hits vs burning players', Status.UNCHANGED),
            (Kind.POSITIVE, '25% fire resistance while active', Status.UNCHANGED),
            (Kind.NEGATIVE, '-25% damage penalty', Status.UNCHANGED),
        ]),
        ('Winger', 'Secondary', 'Winger', '', [
            (Kind.POSITIVE, '100% fall damage resistance while equipped', Status.ADDED),
            (Kind.POSITIVE, '+15% damage bonus', Status.UNCHANGED),
            (Kind.POSITIVE, '+25% jump height while active', Status.UNCHANGED),
            (Kind.NEGATIVE, '-60% clip size', Status.UNCHANGED),
        ]),
    ]),
    ('soldier', 'Soldier', '02', [
        ('Air Strike', 'Primary', 'Air_Strike', '', [
            (Kind.POSITIVE, '-15% self damage when rocket jumping', Status.REMOVED),
            (Kind.POSITIVE, '-30% self damage when rocket jumping', Status.ADDED),
            (Kind.POSITIVE, 'Clip size increased on kill', Status.UNCHANGED),
            (Kind.POSITIVE, 'Increased attack speed while blast jumping', Status.UNCHANGED),
            (Kind.NEGATIVE, '-15% damage penalty', Status.UNCHANGED),
            (Kind.NEGATIVE, '-10% explosion radius', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Reduced clip size', Status.UNCHANGED),
        ]),
        ('B.A.S.E. Jumper', 'Secondary', 'B.A.S.E._Jumper', '', [
            (Kind.POSITIVE, '+10% movement speed while equipped', Status.ADDED),
            (Kind.NEUTRAL, "Press 'JUMP' key in the air to deploy. Deployed Parachutes slow your descent.", Status.UNCHANGED),
        ]),
        panic_attack,
        ('Righteous Bison', 'Secondary', 'Righteous_Bison', '', [
            (Kind.POSITIVE, '+70% projectile speed', Status.ADDED),
            (Kind.POSITIVE, 'Does not require ammo', Status.UNCHANGED),
            (Kind.POSITIVE, 'Projectile penetrates enemy targets', Status.UNCHANGED),
            (Kind.POSITIVE, 'Projectile cannot be deflected', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Deals only 20% damage to buildings', Status.UNCHANGED),
        ]),
    ]),
    ('pyro', 'Pyro', '03', [
        ('Base health', 'Class', 'Pyro', '', [
            (Kind.POSITIVE, '+25 base health: 200 HP', Status.ADDED),
        ]),
        ('Backburner', 'Primary', 'Backburner', '', [
            (Kind.POSITIVE, '100% critical hits from behind', Status.UNCHANGED),
            (Kind.NEGATIVE, '+150% airblast cost', Status.REMOVED),
            (Kind.NEGATIVE, '+100% airblast cost', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
        ]),
        ('Degreaser', 'Primary', 'Degreaser', '', [
            (Kind.POSITIVE, '+60% faster switch-to speed', Status.UNCHANGED),
            (Kind.POSITIVE, '+30% faster switch-from speed', Status.UNCHANGED),
            (Kind.NEGATIVE, '+25% airblast cost', Status.REMOVED),
            (Kind.NEGATIVE, '-66% afterburn damage', Status.UNCHANGED),
        ]),
        ('Detonator', 'Secondary', 'Detonator', '', [
            (Kind.POSITIVE, '100% mini-crits vs burning players', Status.UNCHANGED),
            (Kind.NEGATIVE, '+50% damage to self', Status.REMOVED),
            (Kind.NEGATIVE, '-50% afterburn duration', Status.ADDED),
            (Kind.NEGATIVE, '-25% damage penalty', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Alt-Fire: Detonate flare. This weapon reloads automatically when not active', Status.UNCHANGED),
        ]),
        ('Fire Axe', 'Melee', 'Fire_Axe', '', [
            (Kind.POSITIVE, '+15% jump height while equipped', Status.ADDED),
            (Kind.POSITIVE, '+50% primary reserve ammo while equipped', Status.ADDED),
        ]),
        ('Gas Passer', 'Secondary', 'Gas_Passer', '', [
            (Kind.POSITIVE, 'Dealing damage also charges the gas meter', Status.UNCHANGED),
            (Kind.POSITIVE, 'Gas-covered enemies ignite when damaged, including enemy Pyros', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Meter charges in 60 seconds', Status.REMOVED),
            (Kind.NEGATIVE, 'Meter charges in 20 seconds', Status.ADDED),
            (Kind.NEGATIVE, 'Gas meter starts empty and cannot be filled at a resupply cabinet', Status.UNCHANGED),
        ]),
        ('Homewrecker & Maul', 'Melee', 'Homewrecker', '', [
            (Kind.POSITIVE, 'Damage removes Sappers', Status.REMOVED),
            (Kind.POSITIVE, 'While active: 50% less damage and 40% less knockback from Sentries', Status.ADDED),
            (Kind.POSITIVE, '+100% damage vs buildings', Status.UNCHANGED),
            (Kind.NEGATIVE, '-30% primary reserve ammo', Status.ADDED),
            (Kind.NEGATIVE, '-25% damage vs players', Status.UNCHANGED),
        ]),
        panic_attack,
        ('Phlogistinator', 'Primary', 'Phlogistinator', '', [
            (Kind.POSITIVE, 'Build Mmmph by dealing damage; taunt at full Mmmph for critical hits', Status.UNCHANGED),
            (Kind.POSITIVE, 'Invulnerable while Mmmph taunting', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No airblast', Status.REMOVED),
            (Kind.NEGATIVE, 'Airblast costs 30% of current Mmmph and +100% ammo', Status.ADDED),
            (Kind.NEGATIVE, '-7% movement speed while active', Status.ADDED),
            (Kind.NEGATIVE, '-66% afterburn damage', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
        ]),
        ('Scorch Shot', 'Secondary', 'Scorch_Shot', 'blast radius direct hit', [
            (Kind.POSITIVE, 'Flare knocks back target on hit', Status.REMOVED),
            (Kind.POSITIVE, 'Increased knockback on burning players', Status.REMOVED),
            (Kind.POSITIVE, '100% mini-crits vs burning players', Status.UNCHANGED),
            (Kind.POSITIVE, 'Flare explodes when it hits the ground', Status.UNCHANGED),
            (Kind.NEGATIVE, '-30% explosion radius', Status.ADDED),
            (Kind.NEGATIVE, '-35% self damage force', Status.REMOVED),
            (Kind.NEGATIVE, '-50% afterburn duration', Status.ADDED),
            (Kind.NEGATIVE, '-35% damage penalty', Status.UNCHANGED),
            (Kind.NEUTRAL, 'This weapon reloads automatically when not active', Status.UNCHANGED),
        ]),
        ('Sharpened Volcano Fragment', 'Melee', 'Sharpened_Volcano_Fragment', '', [
            (Kind.POSITIVE, 'Missing health increases direct melee damage up to +50%', Status.ADDED),
            (Kind.POSITIVE, 'While held, gain +10% / +25% / +30% / +40% movement speed below 80% / 60% / 40% / 20% health', Status.ADDED),
            (Kind.POSITIVE, 'On Hit: target is engulfed in flames', Status.UNCHANGED),
            (Kind.NEGATIVE, '-20% damage penalty', Status.UNCHANGED),
       ]),
        ('Thermal Thruster', 'Secondary', 'Thermal_Thruster', '', [
            (Kind.POSITIVE, 'Launches the Pyro in the direction aimed', Status.UNCHANGED),
            (Kind.POSITIVE, 'Deal 3x falling damage to enemies landed on', Status.UNCHANGED),
            (Kind.POSITIVE, 'Push enemies back when landing', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Extra deploy and holster delays', Status.REMOVED),
        ]),
    ]),
    ('demoman', 'Demoman', '04', [
        ('B.A.S.E. Jumper', 'Primary', 'B.A.S.E._Jumper', '', [
            (Kind.POSITIVE, '+10% movement speed while equipped', Status.ADDED),
            (Kind.NEUTRAL, "Press 'JUMP' key in the air to deploy. Deployed Parachutes slow your descent.", Status.UNCHANGED),
        ]),
        ("Bootlegger & Ali Baba's Wee Booties", 'Primary', 'Bootlegger', '', [
            (Kind.POSITIVE, '+10% faster move speed on wearer (shield required)', Status.REMOVED),
            (Kind.POSITIVE, '+10% melee damage', Status.ADDED),
            (Kind.POSITIVE, '+25 max health on wearer', Status.UNCHANGED),
            (Kind.POSITIVE, '+200% increase in turning control while charging', Status.UNCHANGED),
            (Kind.POSITIVE, 'Melee kills refill 25% of your charge meter', Status.UNCHANGED),
        ]),
        ('Claidheamh Mòr', 'Melee', 'Claidheamh_M%C3%B2r', '', [
            (Kind.POSITIVE, 'This weapon has a large melee range', Status.UNCHANGED),
            (Kind.POSITIVE, '0.5 sec increase in charge duration while active', Status.UNCHANGED),
            (Kind.POSITIVE, 'Melee kills refill 25% of your charge meter', Status.UNCHANGED),
            (Kind.NEGATIVE, '15% damage vulnerability while active', Status.REMOVED),
            (Kind.NEGATIVE, 'Deploys and holsters slower', Status.REMOVED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
        ]),
        ('Eyelander & reskins', 'Melee', 'Eyelander', '', [
            (Kind.POSITIVE, 'This weapon has a large melee range', Status.UNCHANGED),
            (Kind.POSITIVE, 'Gives increased speed and health with every head you take', Status.UNCHANGED),
            (Kind.NEGATIVE, '-5% movement speed while active', Status.ADDED),
            (Kind.NEGATIVE, 'Deploys and holsters slower', Status.REMOVED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            (Kind.NEGATIVE, '-25 max health on wearer', Status.UNCHANGED),
        ]),
        ('Loch-n-Load', 'Primary', 'Loch-n-Load', 'blast radius', [
            (Kind.POSITIVE, '+20% damage vs buildings', Status.REMOVED),
            (Kind.POSITIVE, '+25% projectile speed', Status.UNCHANGED),
            (Kind.NEGATIVE, '-25% clip size', Status.REMOVED),
            (Kind.NEGATIVE, '-20% reload speed', Status.ADDED),
            (Kind.NEGATIVE, '-25% explosion radius', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Launched bombs shatter on surfaces', Status.UNCHANGED),
        ]),
        ('Ullapool Caber', 'Melee', 'Ullapool_Caber', '', [
            (Kind.POSITIVE, 'Explosive direct hits deal base damage equal to current health, minimum 100', Status.ADDED),
            (Kind.POSITIVE, 'Non-Caber kills recharge the explosion', Status.ADDED),
            (Kind.NEGATIVE, 'This weapon deploys 100% slower', Status.REMOVED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Splash and self-damage remain; the direct target takes no bonus explosion damage', Status.ADDED),
        ]),
    ]),
    ('heavy', 'Heavy', '05', [
        ('Base movement speed', 'Class', 'Heavy', '', [
            (Kind.POSITIVE, 'Base movement speed increased from 230 to 240 Hammer units per second', Status.ADDED),
        ]),
        ('Buffalo Steak Sandvich', 'Secondary', 'Buffalo_Steak_Sandvich', '', [
            (Kind.NEGATIVE, '+20% damage vulnerability while active', Status.REMOVED),
            (Kind.NEUTRAL, 'After consuming, move speed is increased, attacks mini-crit, and the player may only use melee weapons. Lasts 16 seconds. Alt-fire: Share with a friend (Medium Health Kit) Who needs bread?', Status.UNCHANGED),
        ]),
        ('Dalokohs Bar & Fishcake', 'Secondary', 'Dalokohs_Bar', '', [
            (Kind.POSITIVE, '-50% eating time', Status.ADDED),
            (Kind.POSITIVE, 'Adds +50 max health for 30 seconds', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Eat to gain up to 100 health. Alt-fire: Share chocolate with a friend (Small Health Kit)', Status.UNCHANGED),
        ]),
        ('Eviction Notice', 'Melee', 'Eviction_Notice', '', [
            (Kind.POSITIVE, '+40% faster firing speed', Status.UNCHANGED),
            (Kind.POSITIVE, 'On Hit: Gain a speed boost', Status.UNCHANGED),
            (Kind.POSITIVE, '+15% faster move speed on wearer', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Maximum health is drained while item is active', Status.REMOVED),
            (Kind.NEGATIVE, 'Marked-for-Death while active and briefly after holstering', Status.ADDED),
            (Kind.NEGATIVE, '-60% damage penalty', Status.UNCHANGED),
        ]),
        ('Fists of Steel', 'Melee', 'Fists_of_Steel', '', [
            (Kind.POSITIVE, '-40% damage from ranged sources while active', Status.UNCHANGED),
            (Kind.NEGATIVE, '-40% maximum overheal on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-100% maximum overheal on wearer', Status.ADDED),
            (Kind.NEGATIVE, '+100% damage from melee sources while active', Status.UNCHANGED),
            (Kind.NEGATIVE, '-40% health from healers', Status.UNCHANGED),
            (Kind.NEGATIVE, '100% slower holster speed', Status.UNCHANGED),
        ]),
        ('Gloves of Running Urgently & reskins', 'Melee', 'Gloves_of_Running_Urgently', '', [
            (Kind.POSITIVE, '+30% faster move speed on wearer', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Maximum health is drained while item is active', Status.REMOVED),
            (Kind.NEGATIVE, 'Marked-for-Death while active and briefly after holstering', Status.ADDED),
            (Kind.NEGATIVE, 'This weapon holsters 50% slower', Status.UNCHANGED),
        ]),
        ('Natascha', 'Primary', 'Natascha', '', [
            (Kind.POSITIVE, '+15% movement speed while active', Status.ADDED),
            (Kind.POSITIVE, 'On hit: slows target', Status.REMOVED),
            (Kind.POSITIVE, '20% damage resistance when below 50% health and spun up', Status.REMOVED),
            (Kind.NEGATIVE, '-25% damage penalty', Status.UNCHANGED),
            (Kind.NEGATIVE, '30% slower spin-up time', Status.UNCHANGED),
        ]),
        panic_attack,
        ('Tomislav', 'Primary', 'Tomislav', '', [
            (Kind.POSITIVE, '20% faster spin up time', Status.UNCHANGED),
            (Kind.POSITIVE, '20% more accurate', Status.UNCHANGED),
            (Kind.POSITIVE, 'Silent Killer: No barrel spin sound', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.REMOVED),
            (Kind.NEGATIVE, '25% slower firing speed', Status.ADDED),
        ]),
    ]),
    ('engineer', 'Engineer', '06', [
        panic_attack,
        ('Pomson 6000', 'Primary', 'Pomson_6000', '', [
            (Kind.POSITIVE, 'On Hit: Victim loses up to 10% Medigun charge', Status.REMOVED),
            (Kind.POSITIVE, 'On Hit: Victim loses up to 20% cloak', Status.REMOVED),
            (Kind.POSITIVE, 'Does not require ammo', Status.UNCHANGED),
            (Kind.POSITIVE, 'Projectile cannot be deflected', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Requires reloading', Status.REMOVED),
            (Kind.NEGATIVE, '10% slower firing speed', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.ADDED),
            (Kind.NEGATIVE, 'Deals only 20% damage to buildings', Status.UNCHANGED),
        ]),
        ('Short Circuit', 'Secondary', 'Short_Circuit', '', [
            (Kind.POSITIVE, 'Alt-Fire: Launches a projectile-consuming energy ball', Status.UNCHANGED),
            (Kind.POSITIVE, 'No reload necessary', Status.UNCHANGED),
            (Kind.NEGATIVE, '-25 max health on wearer', Status.ADDED),
            (Kind.NEGATIVE, 'Costs 65 metal per energy ball', Status.REMOVED),
            (Kind.NEGATIVE, 'Costs 120 metal per energy ball', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Per Shot: -5 ammo', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Uses metal for ammo', Status.UNCHANGED),
        ]),
        ('Southern Hospitality', 'Melee', 'Southern_Hospitality', '', [
            (Kind.POSITIVE, 'On hit: Knocks enemies away', Status.ADDED),
            (Kind.POSITIVE, 'On Hit: Bleed for 5 seconds', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% fire damage vulnerability on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-10 max health', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
        ]),
        ('Wrangler & reskins', 'Secondary', 'Wrangler', '', [
            (Kind.POSITIVE, 'While active: 50% resistance to Sentry Gun damage', Status.ADDED),
            (Kind.NEGATIVE, 'Sentry shield reduced to 35%', Status.ADDED),
            (Kind.NEGATIVE, 'While active: lose 8 health per second, stopping at 1 HP', Status.ADDED),
            (Kind.NEUTRAL, 'Take manual control of your Sentry Gun. Wrangled sentries gain a shield that reduces damage and repairs by 66%. Sentries are disabled for 3 seconds after becoming unwrangled', Status.UNCHANGED),
        ]),
    ]),
    ('medic', 'Medic', '07', [
        ('Syringe guns', 'Primary', 'Syringe_Gun', '', [
            (Kind.POSITIVE, 'Automatically reload after 1.3 seconds holstered', Status.ADDED),
            (Kind.NEUTRAL, 'Applies to all Syringe guns', Status.UNCHANGED),
        ]),
        ("Crusader's Crossbow", 'Primary', 'Crusader%27s_Crossbow', '', [
            (Kind.NEGATIVE, '+35% deploy time', Status.ADDED),
            (Kind.NEGATIVE, '-75% max primary ammo on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-93% max primary ammo on wearer', Status.ADDED),
            (Kind.NEGATIVE, 'No headshots', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Fires special bolts that heal teammates and deals damage based on distance traveled This weapon will reload automatically when not active', Status.UNCHANGED),
        ]),
        ('Übersaw', 'Melee', '%C3%9Cbersaw', '', [
            (Kind.POSITIVE, 'On Hit: Add 25% ÜberCharge', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.REMOVED),
            (Kind.NEGATIVE, '30% slower firing speed', Status.ADDED),
        ]),
        ('Vaccinator', 'Secondary', 'Vaccinator', '', [
            (Kind.POSITIVE, '+67% ÜberCharge rate', Status.REMOVED),
            (Kind.POSITIVE, 'Press your reload key to cycle through resist types. While healing, provides you and your target with a constant 10% resistance to the selected damage type', Status.UNCHANGED),
            (Kind.NEGATIVE, '-66% Overheal build rate', Status.UNCHANGED),
            (Kind.NEGATIVE, '-33% ÜberCharge rate on Overhealed patients', Status.UNCHANGED),
            (Kind.NEUTRAL, 'ÜberCharge provides a 2.5 second resistance bubble that blocks 75% base damage and 100% crit damage of the selected type to the Medic and Patient', Status.UNCHANGED),
        ]),
        ('Vita-Saw', 'Melee', 'Vita-Saw', '', [
            (Kind.POSITIVE, 'Collect the organs of people you hit', Status.REMOVED),
            (Kind.POSITIVE, 'A percentage of your ÜberCharge is retained on death based on organs harvested, up to 60%', Status.REMOVED),
            (Kind.POSITIVE, 'Spawn with 40% ÜberCharge', Status.ADDED),
            (Kind.NEGATIVE, "Replacing the Vita-Saw with another melee weapon empties the Medigun's charge.", Status.ADDED),
            (Kind.NEGATIVE, '-10 max health on wearer', Status.UNCHANGED),
        ]),
    ]),
    ('sniper', 'Sniper', '08', [
        ('Sniper rifles', 'Primary', 'Sniper_Rifle', '', [
            (Kind.POSITIVE, '+25% firing rate and +25% base charge rate', Status.ADDED),
            (Kind.NEGATIVE, '-25% damage', Status.ADDED),
            (Kind.NEGATIVE, '14 maximum reserve ammo', Status.ADDED),
            (Kind.NEGATIVE, 'Shots leave tracers', Status.ADDED),
            (Kind.NEUTRAL, 'Applies to all sniper rifles', Status.UNCHANGED),
        ]),
        ('Bushwacka', 'Melee', 'Bushwacka', '', [
            (Kind.POSITIVE, 'Crits whenever it would normally mini-crit', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% damage vulnerability while active', Status.REMOVED),
            (Kind.NEGATIVE, '-15 maximum health on wearer', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
        ]),
        ("Cleaner's Carbine", 'Secondary', 'Cleaner%27s_Carbine', '', [
            (Kind.POSITIVE, 'Secondary fire when charged grants mini-crits for 8 seconds', Status.REMOVED),
            (Kind.POSITIVE, 'Dealing damage fills charge meter', Status.REMOVED),
            (Kind.POSITIVE, 'Crits whenever it would normally mini-crit', Status.ADDED),
            (Kind.NEGATIVE, '25% slower firing speed', Status.REMOVED),
            (Kind.NEGATIVE, '35% slower firing speed', Status.ADDED),
            (Kind.NEGATIVE, '-20% clip size', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
        ]),
        ('Cozy Camper', 'Secondary', 'Cozy_Camper', '', [
            (Kind.POSITIVE, 'No flinching when aiming and fully charged', Status.REMOVED),
            (Kind.POSITIVE, '+4 health regenerated per second on wearer', Status.UNCHANGED),
            (Kind.POSITIVE, 'Knockback reduced by 20% when aiming', Status.UNCHANGED),
        ]),
        ("Darwin's Danger Shield", 'Secondary', 'Darwin%27s_Danger_Shield', '', [
            (Kind.POSITIVE, 'No flinching when aiming and fully charged', Status.ADDED),
            (Kind.POSITIVE, '+50% fire damage resistance on wearer', Status.REMOVED),
            (Kind.POSITIVE, 'Immune to the effects of afterburn', Status.REMOVED),
        ]),
        ('Huntsman', 'Primary', 'Huntsman', '', [
            (Kind.POSITIVE, '+15% arrow speed', Status.ADDED),
            (Kind.NEGATIVE, '9 maximum arrows', Status.ADDED),
            (Kind.NEGATIVE, 'Full crits become mini-crits except during Kritzkrieg', Status.ADDED),
        ]),
        ('Jarate & reskins', 'Secondary', 'Jarate', '', [
            (Kind.POSITIVE, 'Extinguishing teammates reduces cooldown by -20%', Status.UNCHANGED),
            (Kind.NEGATIVE, '-5% movement speed while equipped', Status.ADDED),
            (Kind.NEGATIVE, 'Does not refill at resupply cabinets', Status.ADDED),
            (Kind.NEUTRAL, 'Coated enemies take mini-crits Can be used to extinguish fires', Status.UNCHANGED),
        ]),
        ('Razorback', 'Secondary', 'Razorback', '', [
            (Kind.POSITIVE, 'Blocks a single backstab attempt', Status.UNCHANGED),
            (Kind.NEGATIVE, '-40 maximum health (85 base HP)', Status.ADDED),
            (Kind.NEGATIVE, '-100% maximum overheal on wearer', Status.UNCHANGED),
        ]),
        ('The Classic', 'Primary', 'Classic', '', [
            (Kind.POSITIVE, 'Charge and fire shots independent of zoom', Status.UNCHANGED),
            (Kind.NEGATIVE, '-10% damage on body shot', Status.REMOVED),
            (Kind.NEGATIVE, 'No headshots unless fully charged', Status.UNCHANGED),
        ]),
        ("Tribalman's Shiv", 'Melee', 'Tribalman%27s_Shiv', '', [
            (Kind.POSITIVE, 'On hit: Knocks enemies away', Status.ADDED),
            (Kind.POSITIVE, 'On Hit: Bleed for 6 seconds', Status.UNCHANGED),
            (Kind.NEGATIVE, '-50% damage penalty', Status.UNCHANGED),
        ]),
    ]),
    ('spy', 'Spy', '09', [
        ('Knives', 'Melee', 'Knife', '', [
            (Kind.NEGATIVE, '-5% movement speed while active, unless disguised or cloaked', Status.ADDED),
            (Kind.NEUTRAL, 'Applies to all Knives', Status.UNCHANGED),
        ]),
        ('Sappers', 'Building', 'Sapper', '', [
            (Kind.POSITIVE, 'Holding a sapper while disguised lets you walk at base movement speed', Status.ADDED),
            (Kind.NEUTRAL, 'Applies to all Sappers', Status.UNCHANGED),
        ]),
        ('Ambassador', 'Primary', 'Ambassador', '', [
            (Kind.POSITIVE, 'Critical damage has a minimum of 70 before resistance', Status.ADDED),
            (Kind.POSITIVE, 'Crits on headshot', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Critical damage is affected by range', Status.UNCHANGED),
            (Kind.NEGATIVE, '-15% damage penalty', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
        ]),
        ('Dead Ringer', 'PDA', 'Dead_Ringer', '', [
            (Kind.POSITIVE, '+50% cloak regen rate', Status.UNCHANGED),
            (Kind.POSITIVE, '+40% cloak duration', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Deploy time increased, 0.8 seconds before feign death is active', Status.ADDED),
            (Kind.NEGATIVE, '-50% cloak meter when Feign Death is activated', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Cloak Type: Feign Death. Leave a fake corpse on taking damage and temporarily gain invisibility, speed and damage resistance', Status.UNCHANGED),
        ]),
        ('Diamondback', 'Primary', 'Diamondback', 'heal healing', [
            (Kind.POSITIVE, 'Gives one guaranteed critical hit for each building destroyed with your sapper attached or backstab kill', Status.REMOVED),
            (Kind.POSITIVE, 'Restore 10 HP on hit and 50 HP on kills, capped at maximum health', Status.ADDED),
            (Kind.NEGATIVE, '6 base reserve ammo', Status.ADDED),
            (Kind.NEGATIVE, '-15% damage penalty', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
        ]),
        ('Enforcer', 'Primary', 'Enforcer', '', [
            (Kind.POSITIVE, 'Attacks pierce damage resistance effects and bonuses', Status.REMOVED),
            (Kind.POSITIVE, 'On Hit: Marks one target for death', Status.ADDED),
            (Kind.POSITIVE, '+20% damage bonus while disguised', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Clip size is 2 and reserve ammo is 3', Status.ADDED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
        ]),
        ('Invisibility Watch', 'PDA', 'Invis_Watch', '', [
            (Kind.POSITIVE, '+20% movement speed while cloaked', Status.ADDED),
            (Kind.NEUTRAL, 'Alt-Fire: Turn invisible. Cannot attack while invisible. Bumping in to enemies will make you slightly visible to enemies', Status.UNCHANGED),
        ]),
        ('Red-Tape Recorder', 'Building', 'Red-Tape_Recorder', '', [
            (Kind.POSITIVE, 'Reverses enemy building construction', Status.REMOVED),
            (Kind.POSITIVE, 'Disables buildings for up to 20 seconds; takes an extra Wrench swing to remove', Status.ADDED),
            (Kind.NEGATIVE, '-100% sapper damage penalty', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Does not damage or downgrade buildings', Status.ADDED),
        ]),
        ('Your Eternal Reward & Wanga Prick', 'Melee', 'Your_Eternal_Reward', '', [
            (Kind.POSITIVE, 'Upon a successful backstab against a human target, you rapidly disguise as your victim', Status.UNCHANGED),
            (Kind.POSITIVE, 'Silent Killer: No attack noise from backstabs', Status.UNCHANGED),
            (Kind.NEGATIVE, '+33% cloak drain rate', Status.REMOVED),
            (Kind.NEGATIVE, 'Normal disguises require (and consume) a full cloak meter', Status.UNCHANGED),
        ]),
    ]),
]
