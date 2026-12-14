"""Ordered guide data. Each attribute is (kind, text, status); the final entry is an explanation string.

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


def with_slot(card, slot):
    """Copy a shared card for a class that uses a different weapon slot."""
    name, _, wiki, aliases, attributes = card
    return (name, slot, wiki, aliases, attributes.copy())


# Card: (name, slot, Wiki slug, search aliases, attributes ending in an explanation)
panic_attack = ('Panic Attack', 'Secondary', 'Panic_Attack', '', [
    (Kind.POSITIVE, '+50% bullets per shot', Status.UNCHANGED),
    (Kind.POSITIVE, '50% faster deploy time', Status.UNCHANGED),
    (Kind.NEGATIVE, 'Successive shots become less accurate', Status.REMOVED),
    (Kind.NEGATIVE, '10% less accurate', Status.ADDED),
    (Kind.NEGATIVE, '-20% damage penalty', Status.UNCHANGED),
    (Kind.NEUTRAL, 'Fires a wide, fixed shot pattern', Status.UNCHANGED),
    'Vanilla accuracy loss per shot was buggy.',
])
base_jumper = ('B.A.S.E. Jumper', 'Secondary', 'B.A.S.E._Jumper', '', [
    (Kind.POSITIVE, '+10% movement speed while equipped', Status.ADDED),
    (Kind.NEUTRAL, "Press 'JUMP' key in the air to deploy. Deployed Parachutes slow your descent.", Status.UNCHANGED),
    'Was nerfed a bit too hard.\nGiving it some side-utility should give it a niche.',
])

# Class: (id, label, number, cards)
CLASSES = [
    ('general', 'All Classes', '', [
        ('Stock melee & reskins', 'Equipment', '', '', [
            (Kind.POSITIVE, '+50% primary reserve ammo while equipped (except Spy)', Status.ADDED),
            'Most stock melees except spy knives provide little compared with unlocks. This helps give them a viable option.',
        ]),
        ('Melee draw & holster', 'Handling', '', '', [
            (Kind.POSITIVE, 'Removed melee deployment speed penalties.', Status.ADDED),
            'Draw and holster penalties are buggy on top of being annoying.',
        ]),
        ('Weapon drops', 'Server', '', '', [
            (Kind.NEUTRAL, 'Weapons no longer drop on death.', Status.ADDED),
            'Allowing players to pick weapons from the floor creates a whole category of bugs possible. It\'s not worth the hassle.',
        ]),
    ]),
    ('scout', 'Scout', '01', [
        ("Baby Face's Blaster", 'Primary', 'Baby_Face%27s_Blaster', '', [
            (Kind.POSITIVE, 'On Hit: Builds Boost', Status.UNCHANGED),
            (Kind.POSITIVE, 'Run speed increased with Boost', Status.UNCHANGED),
            (Kind.NEGATIVE, '10% slower move speed on wearer', Status.REMOVED),
            (Kind.NEGATIVE, 'Boost reduced on air jumps', Status.REMOVED),
            (Kind.NEGATIVE, 'Double jumping is disabled', Status.ADDED),
            (Kind.NEGATIVE, '-34% clip size', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Boost reduced when hit', Status.UNCHANGED),
            'Vanilla version is too punishing.\nSetting the movement speed floor of the boost to base scout speed reduces the whiplash of losing boost, at the cost of double jumping.'
        ]),
        ('Back Scatter', 'Primary', 'Back_Scatter', '', [
            (Kind.POSITIVE, 'Mini-crits targets from behind at close range', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% less accurate', Status.REMOVED),
            (Kind.NEGATIVE, '-34% clip size', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'Vanilla version is too niche and fiddly to be used.\n Removing the accuracy malus should make it a proper sidegrade.'
        ]),
        ('Candy Cane', 'Melee', 'Candy_Cane', '', [
            (Kind.POSITIVE, 'On Kill: A small health pack is dropped', Status.UNCHANGED),
            (Kind.NEGATIVE, '25% explosive damage vulnerability on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-7% movement speed while equipped', Status.ADDED),
            'In general vulnerabilities to specific damage is bad design, and here the weapon made pipes and rockets 1-shot you. The slower base speed is an indirect loss of survivability without making it unusable (hopefully).',
        ]),
        ("Fan O'War", 'Melee', 'Fan_O%27War', '', [
            (Kind.POSITIVE, 'This weapon has a large melee range', Status.ADDED),
            (Kind.POSITIVE, 'Mini-crits become critical hits', Status.UNCHANGED),
            (Kind.POSITIVE, 'On Hit: Marks one target for death', Status.UNCHANGED),
            (Kind.NEGATIVE, '30% slower swing speed', Status.ADDED),
            (Kind.NEGATIVE, '-75% damage penalty', Status.UNCHANGED),
            'Giving it a longer reach helps viability, the new swing malus is so that missing is a tad more punishing.',
        ]),
        ('Mad Milk & reskins', 'Secondary', 'Mad_Milk', 'mutated milk', [
            (Kind.POSITIVE, 'Damage dealt to coated enemies restores health', Status.UNCHANGED),
            (Kind.POSITIVE, 'Can be used to extinguish teammates', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Does not refill at resupply cabinets', Status.ADDED),
            (Kind.NEUTRAL, 'Recharges over time', Status.UNCHANGED),
            'No more resupply spam.',
        ]),
        ("Pretty Boy's Pocket Pistol", 'Secondary', 'Pretty_Boy%27s_Pocket_Pistol', '', [
            (Kind.POSITIVE, '+15% faster firing speed', Status.REMOVED),
            (Kind.POSITIVE, 'On Hit: Gain up to +3 health', Status.UNCHANGED),
            (Kind.NEGATIVE, '-25% clip size', Status.REMOVED),
            (Kind.NEGATIVE, '-42% clip size', Status.ADDED),
            'This was a straight upgrade. It should be more in line with other unlocks now.',
        ]),
        ('Sandman', 'Melee', 'Sandman', '', [
            (Kind.POSITIVE, 'On Ball Hit: Marks one target for death', Status.ADDED),
            (Kind.POSITIVE, 'Alt-Fire: Launches a ball', Status.UNCHANGED),
            (Kind.NEGATIVE, '-15 max health on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-10% jump height while equipped', Status.ADDED),
            'The slow malus is buggy and annoying, and less health on a close quarters light class like scout is too punitive. Changes keep the concept while making downside still impact survivability indirectly.',
        ]),
        ('Shortstop', 'Primary', 'Shortstop', '', [
            (Kind.POSITIVE, '+30% reload speed', Status.ADDED),
            (Kind.NEGATIVE, 'Increase in push force taken from damage and airblast', Status.REMOVED),
            (Kind.NEUTRAL, 'Holds a 4-shot clip and reloads its entire clip at once', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Alt-Fire to shove an opponent', Status.UNCHANGED),
            'The shortstop was a downgrade. It should now be a mid-range harassment tool like intended.',
        ]),
        ('Sun-on-a-Stick', 'Melee', 'Sun-on-a-Stick', '', [
            (Kind.POSITIVE, 'Every third hit ignites the victim', Status.ADDED),
            (Kind.POSITIVE, '100% critical hits vs burning players', Status.UNCHANGED),
            (Kind.POSITIVE, '25% fire resistance while active', Status.UNCHANGED),
            (Kind.NEGATIVE, '-25% damage penalty', Status.UNCHANGED),
            'Scout bats in general are not competitive with using the scattergun. The sun-on-a-stick expected you to cooperate with a pyro. The 3rd-hit mechanic added should help it stanc on it\'s own.',
        ]),
        ('Winger', 'Secondary', 'Winger', '', [
            (Kind.POSITIVE, '100% fall damage resistance while equipped', Status.ADDED),
            (Kind.POSITIVE, '+15% damage bonus', Status.UNCHANGED),
            (Kind.POSITIVE, '+25% jump height while active', Status.UNCHANGED),
            (Kind.NEGATIVE, '-60% clip size', Status.UNCHANGED),
            'Vanilla version is underwhelming. Fall damage resistance should cement it as a jumping scouts\' weapon.',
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
            'Air Strike pushes you to rocket jump but the health cost held it back. This should make it more viable to go dive-bombing.',
        ]),
        base_jumper,
        panic_attack,
        ('Righteous Bison', 'Secondary', 'Righteous_Bison', '', [
            (Kind.POSITIVE, '+70% projectile speed', Status.ADDED),
            (Kind.POSITIVE, 'Does not require ammo', Status.UNCHANGED),
            (Kind.POSITIVE, 'Projectile penetrates enemy targets', Status.UNCHANGED),
            (Kind.POSITIVE, 'Projectile cannot be deflected', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Deals only 20% damage to buildings', Status.UNCHANGED),
            'Vanilla version is hot trash. Now you might actually hit something.',
        ]),
    ]),
    ('pyro', 'Pyro', '03', [
        ('Base health', 'Class', 'Pyro', '', [
            (Kind.POSITIVE, '+25 base health: 200 HP', Status.ADDED),
            'Pyro is pretty weak as a class.\nSome survivability should help.',
        ]),
        ('Backburner', 'Primary', 'Backburner', '', [
            (Kind.POSITIVE, '100% critical hits from behind', Status.UNCHANGED),
            (Kind.NEGATIVE, '+150% airblast cost', Status.REMOVED),
            (Kind.NEGATIVE, '+100% airblast cost', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'Vanilla version allows only 4 airblasts max using all ammo. Bumping it to 5.',
        ]),
        ('Degreaser', 'Primary', 'Degreaser', '', [
            (Kind.POSITIVE, '+60% faster switch-to speed', Status.UNCHANGED),
            (Kind.POSITIVE, '+30% faster switch-from speed', Status.UNCHANGED),
            (Kind.NEGATIVE, '+25% airblast cost', Status.REMOVED),
            (Kind.NEGATIVE, '-66% afterburn damage', Status.UNCHANGED),
            'Valve gave a general switch speed buff and made this weapon effectively worse than stock. Removing a downside to make it less bad.',
        ]),
        ('Detonator', 'Secondary', 'Detonator', '', [
            (Kind.POSITIVE, '100% mini-crits vs burning players', Status.UNCHANGED),
            (Kind.NEGATIVE, '+50% damage to self', Status.REMOVED),
            (Kind.NEGATIVE, '-50% afterburn duration', Status.ADDED),
            (Kind.NEGATIVE, '-25% damage penalty', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Alt-Fire: Detonate flare. This weapon reloads automatically when not active', Status.UNCHANGED),
            'This weapon is the bread and butter of combo pyro but the health cost and potential for spam needed adjustment.',
        ]),
        ('Fire Axe', 'Melee', 'Fire_Axe', '', [
            (Kind.POSITIVE, '+15% jump height while active', Status.ADDED),
            (Kind.POSITIVE, '+50% primary reserve ammo while equipped', Status.ADDED),
            'Primaro reserve ammo buff helps making the fire axe a decent choice, this jump height buff is a lil something on top.',
        ]),
        ('Gas Passer', 'Secondary', 'Gas_Passer', '', [
            (Kind.POSITIVE, 'Dealing damage also charges the gas meter', Status.UNCHANGED),
            (Kind.POSITIVE, 'Gas-covered enemies ignite when damaged, including enemy Pyros', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Meter charges in 60 seconds', Status.REMOVED),
            (Kind.NEGATIVE, 'Meter charges in 20 seconds', Status.ADDED),
            (Kind.NEGATIVE, 'Gas meter starts empty and cannot be filled at a resupply cabinet', Status.UNCHANGED),
            '60 second cooldown is rough, especially since the effects are so underwhelming.',
        ]),
        ('Homewrecker & Maul', 'Melee', 'Homewrecker', '', [
            (Kind.POSITIVE, 'Damage removes Sappers', Status.REMOVED),
            (Kind.POSITIVE, 'While active: 50% less damage and 40% less knockback from Sentries', Status.ADDED),
            (Kind.POSITIVE, '+100% damage vs buildings', Status.UNCHANGED),
            (Kind.NEGATIVE, '-30% primary reserve ammo', Status.ADDED),
            (Kind.NEGATIVE, '-25% damage vs players', Status.UNCHANGED),
            'These changes help the howrecker do it\'s intended job: destroy enemy buildings.',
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
            'Lack of airblast forced the user to play defensively and spam flares to build Mmmph. These changes should help make the phlog a more well rounded flamethrower.',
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
            'Reduce the obnoxiousness of knockback and spam.',
        ]),
        ('Sharpened Volcano Fragment', 'Melee', 'Sharpened_Volcano_Fragment', '', [
            (Kind.POSITIVE, 'Missing health increases direct melee damage up to +50%', Status.ADDED),
            (Kind.POSITIVE, 'While held, gain +10% / +25% / +30% / +40% movement speed below 80% / 60% / 40% / 20% health', Status.ADDED),
            (Kind.POSITIVE, 'On Hit: target is engulfed in flames', Status.UNCHANGED),
            (Kind.NEGATIVE, '-20% damage penalty', Status.UNCHANGED),
           'Vanilla version is underwhelming. Making it an equalizer-lite should be interesting.',
       ]),
        ('Thermal Thruster', 'Secondary', 'Thermal_Thruster', '', [
            (Kind.POSITIVE, 'Launches the Pyro in the direction aimed', Status.UNCHANGED),
            (Kind.POSITIVE, 'Deal 3x falling damage to enemies landed on', Status.UNCHANGED),
            (Kind.POSITIVE, 'Push enemies back when landing', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Extra deploy and holster delays', Status.REMOVED),
            'Deploy and holster penalties made this clunky to use, and thermal thruster is not great even without them.',
        ]),
    ]),
    ('demoman', 'Demoman', '04', [
        with_slot(base_jumper, 'Primary'),
        ("Bootlegger & Ali Baba's Wee Booties", 'Primary', 'Bootlegger', '', [
            (Kind.POSITIVE, '+10% faster move speed on wearer (shield required)', Status.REMOVED),
            (Kind.POSITIVE, '+10% melee damage', Status.ADDED),
            (Kind.POSITIVE, '+25 max health on wearer', Status.UNCHANGED),
            (Kind.POSITIVE, '+200% increase in turning control while charging', Status.UNCHANGED),
            (Kind.POSITIVE, 'Melee kills refill 25% of your charge meter', Status.UNCHANGED),
            'This gave a little too much to demoknight.\nReplacing the movespeed bonus with damage tones it down.',
        ]),
        ('Claidheamh Mòr', 'Melee', 'Claidheamh_M%C3%B2r', '', [
            (Kind.POSITIVE, 'This weapon has a large melee range', Status.UNCHANGED),
            (Kind.POSITIVE, '0.5 sec increase in charge duration while active', Status.UNCHANGED),
            (Kind.POSITIVE, 'Melee kills refill 25% of your charge meter', Status.UNCHANGED),
            (Kind.NEGATIVE, '15% damage vulnerability while active', Status.REMOVED),
            (Kind.NEGATIVE, 'Deploys and holsters slower', Status.REMOVED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'Vanilla version is the worse of all swords.\nRemoving the damage vulnerability should help.',
        ]),
        ('Eyelander & reskins', 'Melee', 'Eyelander', '', [
            (Kind.POSITIVE, 'This weapon has a large melee range', Status.UNCHANGED),
            (Kind.POSITIVE, 'Gives increased speed and health with every head you take', Status.UNCHANGED),
            (Kind.NEGATIVE, '-5% movement speed while active', Status.ADDED),
            (Kind.NEGATIVE, 'Deploys and holsters slower', Status.REMOVED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            (Kind.NEGATIVE, '-25 max health on wearer', Status.UNCHANGED),
            'The eyelander becomes rapidly unstoppable. A movement malus should make it less obnoxious.',
        ]),
        ('Loch-n-Load', 'Primary', 'Loch-n-Load', 'blast radius', [
            (Kind.POSITIVE, '+20% damage vs buildings', Status.REMOVED),
            (Kind.POSITIVE, '+25% projectile speed', Status.UNCHANGED),
            (Kind.NEGATIVE, '-25% clip size', Status.REMOVED),
            (Kind.NEGATIVE, '-20% reload speed', Status.ADDED),
            (Kind.NEGATIVE, '-25% explosion radius', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Launched bombs shatter on surfaces', Status.UNCHANGED),
            'Loch-n-load\'s smaller clip size made it the weakest primary. Swapping that and the increased buiding damage for a reload speed decrease.',
        ]),
        ('Ullapool Caber', 'Melee', 'Ullapool_Caber', '', [
            (Kind.POSITIVE, 'Explosive direct hits deal base damage equal to current health, minimum 100', Status.ADDED),
            (Kind.POSITIVE, 'Non-Caber kills recharge the explosion', Status.ADDED),
            (Kind.NEGATIVE, 'This weapon deploys 100% slower', Status.REMOVED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Splash and self-damage remain; the direct target takes no bonus explosion damage', Status.ADDED),
            'Vanilla version costs health and doesn\'t 1-shot light classes. Once exploded swings do 55 damage. Then you have to die or find a resupply closet. Making the explosion damage conditional on demo\'s health is a good middle-ground, and refreshing it on kills is nice QoL.',
        ]),
    ]),
    ('heavy', 'Heavy', '05', [
        ('Base movement speed', 'Class', 'Heavy', '', [
            (Kind.POSITIVE, 'Base movement speed increased from 230 to 240 Hammer units per second', Status.ADDED),
            'Heavy is the slowest class and lacks burst repositioning tools. Bumping his speed to match the second slowest seems like decent QoL.',
        ]),
        ('Buffalo Steak Sandvich', 'Secondary', 'Buffalo_Steak_Sandvich', '', [
            (Kind.NEGATIVE, '+20% damage vulnerability while active', Status.REMOVED),
            (Kind.NEUTRAL, 'After consuming, move speed is increased, attacks mini-crit, and the player may only use melee weapons. Lasts 16 seconds. Alt-fire: Share with a friend (Medium Health Kit) Who needs bread?', Status.UNCHANGED),
            'A heavy with his melee out is the easiest threat to avoid. Now He should survive a bit more.',
        ]),
        ('Dalokohs Bar & Fishcake', 'Secondary', 'Dalokohs_Bar', '', [
            (Kind.POSITIVE, '-50% eating time', Status.ADDED),
            (Kind.POSITIVE, 'Adds +50 max health for 30 seconds', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Eat to gain up to 100 health. Alt-fire: Share chocolate with a friend (Small Health Kit)', Status.UNCHANGED),
            'To use the vanilla version you have to stop and eat every 30s. The animation was 4.3s. That\'s a lot of eating.',
        ]),
        ('Eviction Notice', 'Melee', 'Eviction_Notice', '', [
            (Kind.POSITIVE, '+40% faster firing speed', Status.UNCHANGED),
            (Kind.POSITIVE, 'On Hit: Gain a speed boost', Status.UNCHANGED),
            (Kind.POSITIVE, '+15% faster move speed on wearer', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Maximum health is drained while item is active', Status.REMOVED),
            (Kind.NEGATIVE, 'Marked-for-Death while active and briefly after holstering', Status.ADDED),
            (Kind.NEGATIVE, '-60% damage penalty', Status.UNCHANGED),
            'Health drain is buggy. Marked for death did the job fine.',
        ]),
        ('Fists of Steel', 'Melee', 'Fists_of_Steel', '', [
            (Kind.POSITIVE, '-40% damage from ranged sources while active', Status.UNCHANGED),
            (Kind.NEGATIVE, '-40% maximum overheal on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-100% maximum overheal on wearer', Status.ADDED),
            (Kind.NEGATIVE, '+100% damage from melee sources while active', Status.UNCHANGED),
            (Kind.NEGATIVE, '-40% health from healers', Status.UNCHANGED),
            (Kind.NEGATIVE, '100% slower holster speed', Status.UNCHANGED),
            'Heavy is already tanky. This + overheal was a lot to get through.',
        ]),
        ('Gloves of Running Urgently & reskins', 'Melee', 'Gloves_of_Running_Urgently', '', [
            (Kind.POSITIVE, '+30% faster move speed on wearer', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Maximum health is drained while item is active', Status.REMOVED),
            (Kind.NEGATIVE, 'Marked-for-Death while active and briefly after holstering', Status.ADDED),
            (Kind.NEGATIVE, 'This weapon holsters 50% slower', Status.UNCHANGED),
            'Health drain is buggy. Marked for death did the job fine.',
        ]),
        ('Natascha', 'Primary', 'Natascha', '', [
            (Kind.POSITIVE, '+15% movement speed while active', Status.ADDED),
            (Kind.POSITIVE, 'On hit: slows target', Status.REMOVED),
            (Kind.POSITIVE, '20% damage resistance when below 50% health and spun up', Status.REMOVED),
            (Kind.NEGATIVE, '-25% damage penalty', Status.UNCHANGED),
            (Kind.NEGATIVE, '30% slower spin-up time', Status.UNCHANGED),
            'Instead of slowing others, make heavy more nimble.',
        ]),
        panic_attack,
        ('Tomislav', 'Primary', 'Tomislav', '', [
            (Kind.POSITIVE, '20% faster spin up time', Status.UNCHANGED),
            (Kind.POSITIVE, '20% more accurate', Status.UNCHANGED),
            (Kind.POSITIVE, 'Silent Killer: No barrel spin sound', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.REMOVED),
            (Kind.NEGATIVE, '25% slower firing speed', Status.ADDED),
            'The best primary. Toning it down.',
        ]),
    ]),
    ('engineer', 'Engineer', '06', [
        with_slot(panic_attack, 'Primary'),
        ('Pomson 6000', 'Primary', 'Pomson_6000', '', [
            (Kind.POSITIVE, 'On Hit: Victim loses up to 10% Medigun charge', Status.REMOVED),
            (Kind.POSITIVE, 'On Hit: Victim loses up to 20% cloak', Status.REMOVED),
            (Kind.POSITIVE, 'Does not require ammo', Status.UNCHANGED),
            (Kind.POSITIVE, 'Projectile cannot be deflected', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Requires reloading', Status.REMOVED),
            (Kind.NEGATIVE, '10% slower firing speed', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.ADDED),
            (Kind.NEGATIVE, 'Deals only 20% damage to buildings', Status.UNCHANGED),
            'A bad weapon, screwing medics and spies in particular for some reason.\n Making it into a spam weapon to tickle enemies with when you\'re bored.',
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
            'Should not exist. Nerfing it so people don\'t use it as much.',
        ]),
        ('Southern Hospitality', 'Melee', 'Southern_Hospitality', '', [
            (Kind.POSITIVE, 'On hit: Knocks enemies away', Status.ADDED),
            (Kind.POSITIVE, 'On Hit: Bleed for 5 seconds', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% fire damage vulnerability on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-10 max health', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'The knockback should help it fill a defensive weapon role.\nFire vulnerability is bad design, replacing it with max health malus.',
        ]),
        ('Wrangler & reskins', 'Secondary', 'Wrangler', '', [
            (Kind.POSITIVE, 'While active: 50% resistance to Sentry Gun damage', Status.ADDED),
            (Kind.NEGATIVE, 'Sentry shield reduced to 35%', Status.ADDED),
            (Kind.NEGATIVE, 'While active: lose 8 health per second, stopping at 1 HP', Status.ADDED),
            (Kind.NEUTRAL, 'Take manual control of your Sentry Gun. Wrangled sentries gain a shield that reduces damage and repairs by 66%. Sentries are disabled for 3 seconds after becoming unwrangled', Status.UNCHANGED),
            'Vanilla version is way overtuned. Making it a sentry-jumping and sniping tool, not a stalling one.',
        ]),
    ]),
    ('medic', 'Medic', '07', [
        ('Syringe guns', 'Primary', 'Syringe_Gun', '', [
            (Kind.POSITIVE, 'Automatically reload after 1.3 seconds holstered', Status.ADDED),
            (Kind.NEUTRAL, 'Applies to all Syringe guns', Status.UNCHANGED),
            'A little QoL improvement.',
        ]),
        ("Crusader's Crossbow", 'Primary', 'Crusader%27s_Crossbow', '', [
            (Kind.NEGATIVE, '+35% deploy time', Status.ADDED),
            (Kind.NEGATIVE, '-75% max primary ammo on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-93% max primary ammo on wearer', Status.ADDED),
            (Kind.NEGATIVE, 'No headshots', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Fires special bolts that heal teammates and deals damage based on distance traveled This weapon will reload automatically when not active', Status.UNCHANGED),
            'Vanilla version is the best primary. Making it more situational.',
        ]),
        ('Übersaw', 'Melee', '%C3%9Cbersaw', '', [
            (Kind.POSITIVE, 'On Hit: Add 25% ÜberCharge', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.REMOVED),
            (Kind.NEGATIVE, '30% slower firing speed', Status.ADDED),
            'Best Melee. A lil nerf was in order.',
        ]),
        ('Vaccinator', 'Secondary', 'Vaccinator', '', [
            (Kind.POSITIVE, '+67% ÜberCharge rate', Status.REMOVED),
            (Kind.POSITIVE, 'Press your reload key to cycle through resist types. While healing, provides you and your target with a constant 10% resistance to the selected damage type', Status.UNCHANGED),
            (Kind.NEGATIVE, '-66% Overheal build rate', Status.UNCHANGED),
            (Kind.NEGATIVE, '-33% ÜberCharge rate on Overhealed patients', Status.UNCHANGED),
            (Kind.NEUTRAL, 'ÜberCharge provides a 2.5 second resistance bubble that blocks 75% base damage and 100% crit damage of the selected type to the Medic and Patient', Status.UNCHANGED),
            'Should not exist.\nSlower ubercharge rate should make it horrible less often.',
        ]),
        ('Vita-Saw', 'Melee', 'Vita-Saw', '', [
            (Kind.POSITIVE, 'Collect the organs of people you hit', Status.REMOVED),
            (Kind.POSITIVE, 'A percentage of your ÜberCharge is retained on death based on organs harvested, up to 60%', Status.REMOVED),
            (Kind.POSITIVE, 'Spawn with 40% ÜberCharge', Status.ADDED),
            (Kind.NEGATIVE, "Replacing the Vita-Saw with another melee weapon empties the Medigun's charge.", Status.ADDED),
            (Kind.NEGATIVE, '-10 max health on wearer', Status.UNCHANGED),
            'Organ mechanic is interesting but the reward is meh.\nMaking it a tradeoff between short and long term seems better.',
        ]),
    ]),
    ('sniper', 'Sniper', '08', [
        ('Sniper rifles', 'Primary', 'Sniper_Rifle', '', [
            (Kind.POSITIVE, '+25% charging rate', Status.ADDED),
            (Kind.POSITIVE, '+25% firing rate', Status.ADDED),
            (Kind.NEGATIVE, '-25% damage', Status.ADDED),
            (Kind.NEGATIVE, '14 maximum reserve ammo', Status.ADDED),
            (Kind.NEGATIVE, 'Shots leave tracers', Status.ADDED),
            (Kind.NEUTRAL, 'Applies to all sniper rifles', Status.UNCHANGED),
            'Vanilla quickscopes 1-shot light classes. Making it require some charge seems healthier. Ammo change pushes the sniper to move spots more often.',
        ]),
        ('Bushwacka', 'Melee', 'Bushwacka', '', [
            (Kind.POSITIVE, 'Crits whenever it would normally mini-crit', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% damage vulnerability while active', Status.REMOVED),
            (Kind.NEGATIVE, '-15 maximum health on wearer', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'Swapping conditional vulerability with straight max health reduction.',
        ]),
        ("Cleaner's Carbine", 'Secondary', 'Cleaner%27s_Carbine', '', [
            (Kind.POSITIVE, 'Secondary fire when charged grants mini-crits for 8 seconds', Status.REMOVED),
            (Kind.POSITIVE, 'Dealing damage fills charge meter', Status.REMOVED),
            (Kind.POSITIVE, 'Crits whenever it would normally mini-crit', Status.ADDED),
            (Kind.NEGATIVE, '25% slower firing speed', Status.REMOVED),
            (Kind.NEGATIVE, '35% slower firing speed', Status.ADDED),
            (Kind.NEGATIVE, '-20% clip size', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'The vanilla heat mechanic was a nothing burger. Making it into a combo weapon.',
        ]),
        ('Cozy Camper', 'Secondary', 'Cozy_Camper', '', [
            (Kind.POSITIVE, 'No flinching when aiming and fully charged', Status.REMOVED),
            (Kind.POSITIVE, '+4 health regenerated per second on wearer', Status.UNCHANGED),
            (Kind.POSITIVE, 'Knockback reduced by 20% when aiming', Status.UNCHANGED),
            'Flinch immunity was too much, moving it to Darwin\'s Danger Shield.',
        ]),
        ("Darwin's Danger Shield", 'Secondary', 'Darwin%27s_Danger_Shield', '', [
            (Kind.POSITIVE, 'No flinching when aiming and fully charged', Status.ADDED),
            (Kind.POSITIVE, '+50% fire damage resistance on wearer', Status.REMOVED),
            (Kind.POSITIVE, 'Immune to the effects of afterburn', Status.REMOVED),
            'Unlocks to counter a specific class is bad design. Swapping with flinch immunity when charged.',
        ]),
        ('Huntsman', 'Primary', 'Huntsman', '', [
            (Kind.POSITIVE, '+15% arrow speed', Status.ADDED),
            (Kind.NEGATIVE, '9 maximum arrows', Status.ADDED),
            (Kind.NEGATIVE, 'Full crits become mini-crits except during Kritzkrieg', Status.ADDED),
            'Huntsman is inconsistent. Giving it some projectile speed to help wewith that and bringing damage down to match other snipers.',
        ]),
        ('Jarate & reskins', 'Secondary', 'Jarate', '', [
            (Kind.POSITIVE, 'Extinguishing teammates reduces cooldown by -20%', Status.UNCHANGED),
            (Kind.NEGATIVE, '-5% movement speed while equipped', Status.ADDED),
            (Kind.NEGATIVE, 'Does not refill at resupply cabinets', Status.ADDED),
            (Kind.NEUTRAL, 'Coated enemies take mini-crits Can be used to extinguish fires', Status.UNCHANGED),
            'No more resupply spam.\nThe movement speed malus is to help future Bushwacka victims get away.',
        ]),
        ('Razorback', 'Secondary', 'Razorback', '', [
            (Kind.POSITIVE, 'Blocks a single backstab attempt', Status.UNCHANGED),
            (Kind.NEGATIVE, '-40 maximum health (85 base HP)', Status.ADDED),
            (Kind.NEGATIVE, '-100% maximum overheal on wearer', Status.UNCHANGED),
            'Unlocks to counter a specific class is bad design. Health reduction is to help spies gun the wearer down like the dog they are.',
        ]),
        ('The Classic', 'Primary', 'Classic', '', [
            (Kind.POSITIVE, 'Charge and fire shots independent of zoom', Status.UNCHANGED),
            (Kind.NEGATIVE, '-10% damage on body shot', Status.REMOVED),
            (Kind.NEGATIVE, 'No headshots unless fully charged', Status.UNCHANGED),
            'Bodyshot reduction on an already niche weapon is rough.',
        ]),
        ("Tribalman's Shiv", 'Melee', 'Tribalman%27s_Shiv', '', [
            (Kind.POSITIVE, 'On hit: Knocks enemies away', Status.ADDED),
            (Kind.POSITIVE, 'On Hit: Bleed for 6 seconds', Status.UNCHANGED),
            (Kind.NEGATIVE, '-50% damage penalty', Status.UNCHANGED),
            'Helping it be the defensive weapon it is meant to be.',
        ]),
    ]),
    ('spy', 'Spy', '09', [
        ('Knives', 'Melee', 'Knife', '', [
            (Kind.NEGATIVE, '-5% movement speed while active, unless disguised or cloaked', Status.ADDED),
            (Kind.NEUTRAL, 'Applies to all Knives', Status.UNCHANGED),
            'Spy gets a lot of free stuff in this mod. Making undisguised trickstabbing a lil harder.',
        ]),
        ('Sappers', 'Building', 'Sapper', '', [
            (Kind.POSITIVE, 'Holding a sapper while disguised lets you walk at base movement speed', Status.ADDED),
            (Kind.NEUTRAL, 'Applies to all Sappers', Status.UNCHANGED),
            'Spy needs a way to use his normal speed while disguised (per default it matches the class He is disguised as). This is it.',
        ]),
        ('Ambassador', 'Primary', 'Ambassador', '', [
            (Kind.POSITIVE, 'Critical damage has a minimum of 70 before resistance', Status.ADDED),
            (Kind.POSITIVE, 'Crits on headshot', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Critical damage is affected by range', Status.UNCHANGED),
            (Kind.NEGATIVE, '-15% damage penalty', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'Crit damage falloff nerf was a too harsh. Now He\'ll be able to 2-shot light classes at any range.',
        ]),
        ('Dead Ringer', 'PDA', 'Dead_Ringer', '', [
            (Kind.POSITIVE, '+50% cloak regen rate', Status.UNCHANGED),
            (Kind.POSITIVE, '+40% cloak duration', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Deploy time increased, 0.8 seconds before feign death is active', Status.ADDED),
            (Kind.NEGATIVE, '-50% cloak meter when Feign Death is activated', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Cloak Type: Feign Death. Leave a fake corpse on taking damage and temporarily gain invisibility, speed and damage resistance', Status.UNCHANGED),
            'Vanilla version is a free out of jail card. Now you have to think before you act.',
        ]),
        ('Diamondback', 'Primary', 'Diamondback', 'heal healing', [
            (Kind.POSITIVE, 'Gives one guaranteed critical hit for each building destroyed with your sapper attached or backstab kill', Status.REMOVED),
            (Kind.POSITIVE, 'Restore 10 HP on hit and 50 HP on kills, capped at maximum health', Status.ADDED),
            (Kind.NEGATIVE, '6 base reserve ammo', Status.ADDED),
            (Kind.NEGATIVE, '-15% damage penalty', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'Vanilla version is a \'win more\' weapon. Now it is a utility / last resort one.',
        ]),
        ('Enforcer', 'Primary', 'Enforcer', '', [
            (Kind.POSITIVE, 'Attacks pierce damage resistance effects and bonuses', Status.REMOVED),
            (Kind.POSITIVE, 'On Hit: Marks one target for death', Status.ADDED),
            (Kind.POSITIVE, '+20% damage bonus while disguised', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Clip size is 2 and reserve ammo is 3', Status.ADDED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'Vanilla version is too niche. Now it is a utility / support weapon.',
        ]),
        ('Invisibility Watch', 'PDA', 'Invis_Watch', '', [
            (Kind.POSITIVE, '+20% movement speed while cloaked', Status.ADDED),
            (Kind.NEUTRAL, 'Alt-Fire: Turn invisible. Cannot attack while invisible. Bumping in to enemies will make you slightly visible to enemies', Status.UNCHANGED),
            'Vanilla version is the worst watch. Giving it a mobility focus so it takes dead ringer\'s lunch.',
        ]),
        ('Red-Tape Recorder', 'Building', 'Red-Tape_Recorder', '', [
            (Kind.POSITIVE, 'Reverses enemy building construction', Status.REMOVED),
            (Kind.POSITIVE, 'Takes an extra Wrench swing to remove', Status.ADDED),
            (Kind.POSITIVE, 'Disables buildings for up to 20 seconds', Status.ADDED),
            (Kind.NEGATIVE, '-100% sapper damage penalty', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Does not damage or downgrade buildings', Status.ADDED),
            'Downgrading mechanic is weak and buggy. Changing this into a \'keep the engineer busy\' tool.',
        ]),
        ('Your Eternal Reward & Wanga Prick', 'Melee', 'Your_Eternal_Reward', '', [
            (Kind.POSITIVE, 'Upon a successful backstab against a human target, you rapidly disguise as your victim', Status.UNCHANGED),
            (Kind.POSITIVE, 'Silent Killer: No attack noise from backstabs', Status.UNCHANGED),
            (Kind.NEGATIVE, '+33% cloak drain rate', Status.REMOVED),
            (Kind.NEGATIVE, 'Normal disguises require (and consume) a full cloak meter', Status.UNCHANGED),
            'Needs a lil love. Extra cloak drain was overkill, removing it.',
        ]),
    ]),
]
