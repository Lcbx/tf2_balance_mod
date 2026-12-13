"""Ordered guide data. Each attribute is (kind, text, removed, changed).

Cards and their attributes appear on the page in exactly the order listed.
Kind is positive, negative, or neutral; removed and changed control styling.
The optional aliases field supplies search terms not shown on the page.
"""

# Class: (id, label, number, cards)
# Card: (name, slot, Wiki slug, search aliases, attributes)
CLASSES = [
    ('scout', 'Scout', '01', [
        ("Baby Face's Blaster", 'Primary', 'Baby_Face%27s_Blaster', '', [
            ('negative', '10% slower move speed on wearer', True, True),
            ('negative', 'Boost reduced on air jumps', True, True),
            ('negative', 'Double jumping is disabled.', False, True),
            ('positive', 'On Hit: Builds Boost', False, False),
            ('positive', 'Run speed increased with Boost', False, False),
            ('negative', '-34% clip size', False, False),
            ('negative', 'Boost reduced when hit', False, False),
        ]),
        ('Back Scatter', 'Primary', 'Back_Scatter', '', [
            ('negative', '20% less accurate', True, True),
            ('positive', 'Mini-crits targets from behind at close range', False, False),
            ('negative', '-34% clip size', False, False),
            ('negative', 'No random critical hits', False, False),
        ]),
        ('Shortstop', 'Primary', 'Shortstop', '', [
            ('negative', 'Increase in push force taken from damage and airblast', True, True),
            ('positive', '+30% reload speed', False, True),
            ('neutral', 'Holds a 4-shot clip and reloads its entire clip at once.', False, False),
            ('neutral', 'Alt-Fire to shove an opponent.', False, False),
        ]),
        ("Pretty Boy's Pocket Pistol", 'Secondary', 'Pretty_Boy%27s_Pocket_Pistol', '', [
            ('positive', '+15% faster firing speed', True, True),
            ('negative', '-25% clip size', True, True),
            ('negative', '-42% clip size', False, True),
            ('positive', 'On Hit: Gain up to +3 health', False, False),
        ]),
        ('Mad Milk & reskins', 'Secondary', 'Mad_Milk', 'mutated milk', [
            ('negative', 'Does not refill at resupply cabinets', False, True),
            ('positive', 'Damage dealt to coated enemies restores health', False, False),
            ('positive', 'Can be used to extinguish teammates', False, False),
            ('neutral', 'Recharges over time', False, False),
        ]),
    ]),
    ('soldier', 'Soldier', '02', [
        ('Air Strike', 'Primary', 'Air_Strike', '', [
            ('positive', '-15% self damage when rocket jumping', True, True),
            ('positive', '-30% self damage when rocket jumping', False, True),
            ('positive', 'Clip size increased on kill', False, False),
            ('positive', 'Increased attack speed while blast jumping', False, False),
            ('negative', '-15% damage penalty', False, False),
            ('negative', '-10% explosion radius', False, False),
            ('negative', 'Reduced clip size', False, False),
        ]),
        ('Righteous Bison', 'Secondary', 'Righteous_Bison', '', [
            ('positive', '+70% projectile speed', False, True),
            ('positive', 'Does not require ammo', False, False),
            ('positive', 'Projectile penetrates enemy targets', False, False),
            ('positive', 'Projectile cannot be deflected', False, False),
            ('negative', 'Deals only 20% damage to buildings', False, False),
        ]),
        ('B.A.S.E. Jumper', 'Secondary', 'B.A.S.E._Jumper', '', [
            ('positive', '+10% movement speed while equipped', False, True),
            ('neutral', "Press 'JUMP' key in the air to deploy. Deployed Parachutes slow your descent.", False, False),
        ]),
    ]),
    ('pyro', 'Pyro', '03', [
        ('Base health', 'Class', 'Pyro', '', [
            ('positive', '+25 base health: 200 HP', False, True),
        ]),
        ('Degreaser', 'Primary', 'Degreaser', '', [
            ('negative', '+25% airblast cost', True, True),
            ('positive', '+60% faster switch-to speed', False, False),
            ('positive', '+30% faster switch-from speed', False, False),
            ('negative', '-66% afterburn damage', False, False),
        ]),
        ('Backburner', 'Primary', 'Backburner', '', [
            ('negative', '+150% airblast cost', True, True),
            ('negative', '+100% airblast cost', False, True),
            ('positive', '100% critical hits from behind', False, False),
            ('negative', 'No random critical hits', False, False),
        ]),
        ('Phlogistinator', 'Primary', 'Phlogistinator', '', [
            ('negative', 'No airblast', True, True),
            ('negative', 'Airblast costs 30% of current Mmmph and +100% ammo.', False, True),
            ('negative', '-15% damage penalty', False, True),
            ('negative', '-66% afterburn damage', False, True),
            ('positive', 'Build Mmmph by dealing damage; taunt at full Mmmph for critical hits.', False, False),
            ('positive', 'Invulnerable while Mmmph taunting.', False, False),
            ('negative', 'No random critical hits', False, False),
        ]),
        ('Fire Axe', 'Melee', 'Fire_Axe', '', [
            ('positive', '+15% jump height while equipped', False, True),
            ('positive', '+50% primary reserve ammo while equipped', False, True),
        ]),
        ('Gas Passer', 'Secondary', 'Gas_Passer', '', [
            ('negative', 'Recharges in 60 seconds', True, True),
            ('positive', 'Recharges in 20 seconds', False, True),
            ('positive', 'Dealing damage also charges the gas meter', False, False),
            ('positive', 'Gas-covered enemies ignite when damaged, including enemy Pyros', False, False),
            ('negative', 'Gas meter starts empty and cannot be filled at a resupply cabinet', False, False),
        ]),
        ('Scorch Shot', 'Secondary', 'Scorch_Shot', 'blast radius direct hit', [
            ('positive', 'Flare knocks back target on hit', True, True),
            ('positive', 'Increased knockback on burning players', True, True),
            ('negative', '-30% explosion radius', False, True),
            ('negative', '-35% self damage force', True, True),
            ('negative', '-35% damage penalty', False, False),
            ('positive', '100% mini-crits vs burning players', False, False),
            ('positive', 'Flare explodes when it hits the ground', False, False),
            ('neutral', 'This weapon reloads automatically when not active.', False, False),
        ]),
        ('Homewrecker & Maul', 'Melee', 'Homewrecker', '', [
            ('positive', 'Damage removes Sappers', True, True),
            ('positive', 'While active: 50% less damage and 40% less knockback from Sentries.', False, True),
            ('positive', '+100% damage vs buildings', False, False),
            ('negative', '-30% primary reserve ammo', False, True),
            ('negative', '-25% damage vs players', False, False),
        ]),
        ('Sharpened Volcano Fragment', 'Melee', 'Sharpened_Volcano_Fragment', '', [
            ('positive', 'Missing health increases direct melee damage up to +50%.', False, True),
            ('positive', 'While held, gain +10% / +25% / +30% / +40% movement speed below 80% / 60% / 40% / 20% health.', False, True),
        	('positive', 'On Hit: target is engulfed in flames', False, False),
            ('negative', '-20% damage penalty', False, False),
       ]),
    ]),
    ('demoman', 'Demoman', '04', [
        ("Bootlegger & Ali Baba's Wee Booties", 'Primary', 'Bootlegger', '', [
            ('positive', '+10% faster move speed on wearer (shield required)', True, True),
            ('positive', '+10% melee damage', False, True),
            ('positive', '+25 max health on wearer', False, False),
            ('positive', '+200% increase in turning control while charging', False, False),
            ('positive', 'Melee kills refill 25% of your charge meter', False, False),
        ]),
        ('Loch-n-Load', 'Primary', 'Loch-n-Load', 'blast radius', [
            ('positive', '+20% damage vs buildings', True, True),
            ('negative', '-25% clip size', True, True),
            ('negative', '-25% explosion radius', False, False),
            ('negative', '-20% reload speed', False, True),
            ('positive', '+25% projectile speed', False, False),
            ('negative', 'Launched bombs shatter on surfaces', False, False),
        ]),
        ('B.A.S.E. Jumper', 'Primary', 'B.A.S.E._Jumper', '', [
            ('positive', '+10% movement speed while equipped', False, True),
            ('neutral', "Press 'JUMP' key in the air to deploy. Deployed Parachutes slow your descent.", False, False),
        ]),
        ('Eyelander & reskins', 'Melee', 'Eyelander', '', [
            ('negative', '-5% movement speed while active', False, True),
            ('negative', 'Deploys and holsters slower', True, True),
            ('positive', 'This weapon has a large melee range', False, False),
            ('positive', 'Gives increased speed and health with every head you take.', False, False),
            ('negative', 'No random critical hits', False, False),
            ('negative', '-25 max health on wearer', False, False),
        ]),
        ('Ullapool Caber', 'Melee', 'Ullapool_Caber', '', [
            ('positive', 'Explosive direct hits deal base damage equal to current health, minimum 100.', False, True),
            ('positive', 'Non-Caber kills recharge the explosion.', False, True),
            ('negative', 'This weapon deploys 100% slower', True, True),
            ('negative', '20% slower firing speed', False, False),
            ('negative', 'No random critical hits', False, False),
            ('neutral', 'Splash and self-damage remain; the direct target takes no bonus explosion damage.', False, True),
        ]),
    ]),
    ('heavy', 'Heavy', '05', [
        ('Base movement speed', 'Class', 'Heavy', '', [
            ('positive', 'Base movement speed increased from 230 to 240 Hammer units per second.', False, True),
        ]),
        ('Natascha', 'Primary', 'Natascha', '', [
            ('positive', '+15% movement speed while active', False, True),
            ('positive', 'On hit: slows target', True, True),
            ('positive', '20% damage resistance when below 50% health and spun up', True, True),
            ('negative', '-25% damage penalty', False, False),
            ('negative', '30% slower spin-up time', False, False),
        ]),
        ('Tomislav', 'Primary', 'Tomislav', '', [
            ('negative', '20% slower firing speed', True, True),
            ('negative', '25% slower firing speed', False, True),
            ('positive', '20% faster spin up time', False, False),
            ('positive', '20% more accurate', False, False),
            ('positive', 'Silent Killer: No barrel spin sound', False, False),
        ]),
        ('Dalokohs Bar & Fishcake', 'Secondary', 'Dalokohs_Bar', '', [
            ('positive', 'Eating time is halved.', False, True),
            ('positive', 'Adds +50 max health for 30 seconds', False, False),
            ('neutral', 'Eat to gain up to 100 health. Alt-fire: Share chocolate with a friend (Small Health Kit)', False, False),
        ]),
        ('Buffalo Steak Sandvich', 'Secondary', 'Buffalo_Steak_Sandvich', '', [
            ('negative', '+20% damage vulnerability while active', True, True),
            ('neutral', 'After consuming, move speed is increased, attacks mini-crit, and the player may only use melee weapons. Lasts 16 seconds. Alt-fire: Share with a friend (Medium Health Kit) Who needs bread?', False, False),
        ]),
        ('Fists of Steel', 'Melee', 'Fists_of_Steel', '', [
            ('negative', '-40% maximum overheal on wearer', True, True),
            ('negative', '-100% maximum overheal on wearer', False, True),
            ('positive', '-40% damage from ranged sources while active', False, False),
            ('negative', '+100% damage from melee sources while active', False, False),
            ('negative', '-40% health from healers', False, False),
            ('negative', '100% slower holster speed', False, False),
        ]),
        ('Gloves of Running Urgently & reskins', 'Melee', 'Gloves_of_Running_Urgently', '', [
            ('negative', 'Maximum health is drained while item is active', True, True),
            ('negative', 'Marked-for-Death while active and briefly after holstering.', False, True),
            ('positive', '+30% faster move speed on wearer', False, False),
            ('negative', 'This weapon holsters 50% slower', False, False),
        ]),
        ('Eviction Notice', 'Melee', 'Eviction_Notice', '', [
            ('negative', 'Maximum health is drained while item is active', True, True),
            ('negative', 'Marked-for-Death while active and briefly after holstering.', False, True),
            ('positive', '+40% faster firing speed', False, False),
            ('positive', 'On Hit: Gain a speed boost', False, False),
            ('positive', '+15% faster move speed on wearer', False, False),
            ('negative', '-60% damage penalty', False, False),
        ]),
    ]),
    ('engineer', 'Engineer', '06', [
        ('Pomson 6000', 'Primary', 'Pomson_6000', '', [
            ('positive', 'On Hit: Victim loses up to 10% Medigun charge', True, True),
            ('positive', 'On Hit: Victim loses up to 20% cloak', True, True),
            ('negative', 'Requires reloading', True, True),
            ('negative', '10% slower firing speed', False, True),
            ('negative', 'No random critical hits', False, True),
            ('positive', 'Does not require ammo', False, False),
            ('positive', 'Projectile cannot be deflected', False, False),
            ('negative', 'Deals only 20% damage to buildings', False, False),
        ]),
        ('Wrangler & reskins', 'Secondary', 'Wrangler', '', [
            ('negative', 'Lose 8 health per second while active, stopping at 1 HP.', False, True),
            ('neutral', 'Take manual control of your Sentry Gun. Wrangled sentries gain a shield that reduces damage and repairs by 66%. Sentries are disabled for 3 seconds after becoming unwrangled.', False, False),
        ]),
        ('Short Circuit', 'Secondary', 'Short_Circuit', '', [
            ('negative', '-25 max health on wearer', False, True),
            ('negative', 'Costs 65 metal per energy ball.', True, True),
            ('negative', 'Costs 120 metal per energy ball.', False, True),
            ('positive', 'Alt-Fire: Launches a projectile-consuming energy ball.', False, False),
            ('positive', 'No reload necessary', False, False),
            ('negative', 'No random critical hits', False, False),
            ('negative', 'Per Shot: -5 ammo', False, False),
            ('negative', 'Uses metal for ammo', False, False),
        ]),
        ('Southern Hospitality', 'Melee', 'Southern_Hospitality', '', [
            ('positive', 'On hit: Knocks enemies away.', False, True),
            ('positive', 'On Hit: Bleed for 5 seconds', False, False),
            ('negative', '20% fire damage vulnerability on wearer', True, True),
            ('negative', '-10 max health', False, True),
            ('negative', 'No random critical hits', False, False),
        ]),
    ]),
    ('medic', 'Medic', '07', [
        ("Crusader's Crossbow", 'Primary', 'Crusader%27s_Crossbow', '', [
            ('negative', '+35% deploy time', False, True),
            ('negative', 'No headshots', False, False),
            ('negative', '-75% max primary ammo on wearer', False, False),
            ('neutral', 'Fires special bolts that heal teammates and deals damage based on distance traveled This weapon will reload automatically when not active', False, False),
        ]),
        ('Syringe guns', 'Primary', 'Syringe_Gun', '', [
            ('positive', 'Automatically reload after 1.3 seconds holstered.', False, True),
            ('neutral', 'Applies to all syringe guns; their individual stats still apply.', False, False),
        ]),
        ('Vita-Saw', 'Melee', 'Vita-Saw', '', [
            ('positive', 'Collect the organs of people you hit', True, True),
            ('positive', 'A percentage of your ÜberCharge is retained on death based on organs harvested, up to 60%.', True, True),
            ('positive', 'Spawn with 40% ÜberCharge.', False, True),
            ('negative', "Replacing the Vita-Saw with another melee weapon empties the Medigun's charge.", False, True),
            ('negative', '-10 max health on wearer', False, False),
        ]),
        ('Vaccinator', 'Secondary', 'Vaccinator', '', [
            ('positive', '+67% ÜberCharge rate', True, True),
            ('positive', 'Press your reload key to cycle through resist types. While healing, provides you and your target with a constant 10% resistance to the selected damage type.', False, False),
            ('negative', '-66% Overheal build rate', False, False),
            ('negative', '-33% ÜberCharge rate on Overhealed patients', False, False),
            ('neutral', 'ÜberCharge provides a 2.5 second resistance bubble that blocks 75% base damage and 100% crit damage of the selected type to the Medic and Patient.', False, False),
        ]),
    ]),
    ('sniper', 'Sniper', '08', [
        ('Sniper rifles', 'Primary', 'Sniper_Rifle', '', [
            ('positive', '+25% firing rate and +25% base charge rate', False, True),
            ('negative', '-25% damage', False, True),
            ('negative', '14 maximum reserve ammo', False, True),
            ('negative', 'Shots leave tracers.', False, True),
            ('neutral', 'Applies to sniper rifles; their individual stats still apply.', False, False),
        ]),
        ('Huntsman', 'Primary', 'Huntsman', '', [
            ('positive', '+15% arrow speed', False, True),
            ('negative', '9 maximum arrows', False, True),
            ('negative', 'Full crits become mini-crits except during Kritzkrieg.', False, True),
        ]),
        ("Cleaner's Carbine", 'Secondary', 'Cleaner%27s_Carbine', '', [
            ('positive', 'Secondary fire when charged grants mini-crits for 8 seconds', True, True),
            ('positive', 'Dealing damage fills charge meter', True, True),
            ('positive', 'Mini-crits become full crits.', False, True),
            ('negative', '-20% clip size', False, False),
            ('negative', '25% slower firing speed', False, False),
            ('negative', 'No random critical hits', False, False),
        ]),
        ('Jarate & reskins', 'Secondary', 'Jarate', '', [
            ('negative', '-5% movement speed while equipped', False, True),
            ('negative', 'Does not refill at resupply cabinets', False, True),
            ('positive', 'Extinguishing teammates reduces cooldown by -20%', False, False),
            ('neutral', 'Coated enemies take mini-crits Can be used to extinguish fires', False, False),
        ]),
        ('Razorback', 'Secondary', 'Razorback', '', [
            ('negative', '-40 maximum health (85 base HP)', False, True),
            ('positive', 'Blocks a single backstab attempt', False, False),
            ('negative', '-100% maximum overheal on wearer', False, False),
        ]),
        ("Darwin's Danger Shield", 'Secondary', 'Darwin%27s_Danger_Shield', '', [
            ('positive', 'No flinching when aiming and fully charged', False, True),
            ('positive', '+50% fire damage resistance on wearer', True, True),
            ('positive', 'Immune to the effects of afterburn', True, True),
        ]),
        ('Cozy Camper', 'Secondary', 'Cozy_Camper', '', [
            ('positive', 'No flinching when aiming and fully charged', True, True),
            ('positive', '+4 health regenerated per second on wearer', False, False),
            ('positive', 'Knockback reduced by 20% when aiming', False, False),
        ]),
        ("Tribalman's Shiv", 'Melee', 'Tribalman%27s_Shiv', '', [
            ('positive', 'On hit: Knocks enemies away.', False, True),
            ('positive', 'On Hit: Bleed for 6 seconds', False, False),
            ('negative', '-50% damage penalty', False, False),
        ]),
    ]),
    ('spy', 'Spy', '09', [
        ('Knives', 'Melee', 'Knife', '', [
            ('negative', '-5% movement speed while active, unless disguised or cloaked.', False, True),
            ('neutral', 'Attack an enemy from behind to Backstab them for a one hit kill.', False, False),
            ('neutral', 'Applies to all knives; their individual stats still apply.', False, False),
        ]),
        ('Sappers', 'Building', 'Sapper', '', [
            ('positive', 'Holding a sapper while disguised lets you walk at base movement speed.', False, True),
            ('neutral', 'Applies to all Sappers. The Red-Tape Recorder is listed separately below.', False, False),
        ]),
        ('Ambassador', 'Primary', 'Ambassador', '', [
            ('negative', 'Critical damage is affected by range', True, True),
            ('positive', 'Crits on headshot', False, False),
            ('negative', '-15% damage penalty', False, False),
            ('negative', '20% slower firing speed', False, False),
            ('negative', 'No random critical hits', False, False),
        ]),
        ('Diamondback', 'Primary', 'Diamondback', 'heal healing', [
            ('positive', 'Gives one guaranteed critical hit for each building destroyed with your sapper attached or backstab kill', True, True),
            ('positive', 'Restore 10 HP on hit and 50 HP on kills, capped at maximum health.', False, True),
            ('negative', '6 base reserve ammo', False, True),
            ('negative', '-15% damage penalty', False, False),
            ('negative', 'No random critical hits', False, False),
        ]),
        ('Enforcer', 'Primary', 'Enforcer', '', [
            ('positive', 'Attacks pierce damage resistance effects and bonuses', True, True),
            ('positive', 'Marks enemies for death on hit.', False, True),
            ('positive', '+20% damage bonus while disguised', False, False),
            ('negative', 'Clip size is 2 and reserve ammo is 3.', False, True),
            ('negative', '20% slower firing speed', False, False),
            ('negative', 'No random critical hits', False, False),
        ]),
        ('Your Eternal Reward & Wanga Prick', 'Melee', 'Your_Eternal_Reward', '', [
            ('negative', '+33% cloak drain rate', True, True),
            ('positive', 'Upon a successful backstab against a human target, you rapidly disguise as your victim', False, False),
            ('positive', 'Silent Killer: No attack noise from backstabs', False, False),
            ('negative', 'Normal disguises require (and consume) a full cloak meter', False, False),
        ]),
        ('Red-Tape Recorder', 'Building', 'Red-Tape_Recorder', '', [
            ('positive', 'Reverses enemy building construction', True, True),
            ('positive', 'Disables buildings for up to 20 seconds; takes an extra Wrench swing to remove.', False, True),
            ('negative', '-100% sapper damage penalty', False, False),
            ('neutral', 'Does not damage or downgrade buildings.', False, True),
        ]),
        ('Invisibility Watch', 'PDA', 'Invis_Watch', '', [
            ('positive', '+20% movement speed while cloaked', False, True),
            ('neutral', 'Alt-Fire: Turn invisible. Cannot attack while invisible. Bumping in to enemies will make you slightly visible to enemies', False, False),
        ]),
        ('Dead Ringer', 'PDA', 'Dead_Ringer', '', [
            ('negative', 'Deploy time increased, 0.8 seconds before feign death is active.', False, True),
            ('positive', '+50% cloak regen rate', False, False),
            ('positive', '+40% cloak duration', False, False),
            ('negative', '-50% cloak meter when Feign Death is activated', False, False),
            ('neutral', 'Cloak Type: Feign Death. Leave a fake corpse on taking damage and temporarily gain invisibility, speed and damage resistance.', False, False),
        ]),
    ]),
]
