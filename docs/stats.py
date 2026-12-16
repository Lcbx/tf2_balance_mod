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
    (Kind.NEGATIVE, '+15% spread per missing shell', Status.ADDED),
    (Kind.NEGATIVE, '-20% damage penalty', Status.UNCHANGED),
    (Kind.NEUTRAL, 'Fires a wide, fixed shot pattern', Status.UNCHANGED),
    'The consecutive-shot accuracy loss was buggy. Replacing it with a simpler mostly equivalent implementation.',
])
base_jumper = ('B.A.S.E. Jumper', 'Secondary', 'B.A.S.E._Jumper', '', [
    (Kind.POSITIVE, '+10% movement speed while equipped', Status.ADDED),
    (Kind.NEUTRAL, "Press 'JUMP' key in the air to deploy. Deployed Parachutes slow your descent.", Status.UNCHANGED),
    'Was nerfed a bit too hard.\nGiving it some additional utility should help it find a niche.',
])

# Class: (id, label, number, cards)
CLASSES = [
    ('general', 'All Classes', '', [
        ('Stock melee & reskins', 'Equipment', '', '', [
            (Kind.POSITIVE, '+50% primary reserve ammo while equipped (except Spy)', Status.ADDED),
            'Most stock melee weapons offer little compared to their unlockable alternatives. Extra reserve ammo gives them a selling point.',
        ]),
        ('Melee draw & holster', 'Handling', '', '', [
            (Kind.POSITIVE, 'Removed melee deployment speed penalties.', Status.ADDED),
            'Draw and holster penalties are both buggy and annoying.',
        ]),
        ('Weapon drops', 'Server', '', '', [
            (Kind.NEUTRAL, 'Weapons no longer drop on death.', Status.ADDED),
            'Picking up dropped weapons introduces a whole category of potential bugs. It\'s not worth the hassle.',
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
            'The vanilla version is too punishing.\nMaking Scout\'s base speed the minimum reduces the whiplash of losing Boost, at the cost of double jumping.',
        ]),
        ('Back Scatter', 'Primary', 'Back_Scatter', '', [
            (Kind.POSITIVE, 'Mini-crits targets from behind at close range', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% less accurate', Status.REMOVED),
            (Kind.NEGATIVE, '-34% clip size', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'Too situational and fiddly to be worth using.\nRemoving the accuracy penalty should make it a proper sidegrade.',
        ]),
        ('Candy Cane', 'Melee', 'Candy_Cane', '', [
            (Kind.POSITIVE, 'On Kill: A small health pack is dropped', Status.UNCHANGED),
            (Kind.NEGATIVE, '25% explosive damage vulnerability on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-7% movement speed while equipped', Status.ADDED),
            'Damage type vulnerabilities are rarely fun, especially when they turn explosive hits into one-shots. The movement speed penalty indirectly reduces survivability without being as punishing (hopefully).',
        ]),
        ("Fan O'War", 'Melee', 'Fan_O%27War', '', [
            (Kind.POSITIVE, 'This weapon has a large melee range', Status.ADDED),
            (Kind.POSITIVE, 'Mini-crits become critical hits', Status.UNCHANGED),
            (Kind.POSITIVE, 'On Hit: Marks one target for death', Status.UNCHANGED),
            (Kind.NEGATIVE, '30% slower swing speed', Status.ADDED),
            (Kind.NEGATIVE, '-75% damage penalty', Status.UNCHANGED),
            'A longer reach makes marking enemies more practical, while a slower swing speed makes missing more punishing.',
        ]),
        ('Flying Guillotine', 'Secondary', 'Flying_Guillotine', 'cleaver', [
            (Kind.POSITIVE, 'Dealing damage reduces recharge time (full meter at 300 damage)', Status.ADDED),
            (Kind.POSITIVE, 'Long-distance hits reduce recharge time', Status.REMOVED),
            (Kind.NEGATIVE, 'Meter charges in 5 seconds', Status.REMOVED),
            (Kind.NEGATIVE, 'Meter charges in 15 seconds', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            (Kind.NEUTRAL, 'On hit: causes bleeding', Status.UNCHANGED),
            'Vanilla charges fast enough you can nearly use it like a primary. This tones it down and pushes use of the rest of your kit.',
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
            'Essentially a straight upgrade. These changes bring it more in line with other secondary weapons.',
        ]),
        ('Sandman', 'Melee', 'Sandman', '', [
            (Kind.POSITIVE, 'On Ball Hit: Marks one target for death', Status.ADDED),
            (Kind.POSITIVE, 'Alt-Fire: Launches a ball', Status.UNCHANGED),
            (Kind.NEGATIVE, '-15 max health on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-10% jump height while equipped', Status.ADDED),
            'The slowdown mechanic is buggy and annoying, while reduced health is particularly punishing for a close-quarters class like Scout. These changes preserve the weapon\'s concept while indirectly reducing survivability through mobility.',
        ]),
        ('Shortstop', 'Primary', 'Shortstop', '', [
            (Kind.POSITIVE, '+30% reload speed', Status.ADDED),
            (Kind.NEGATIVE, 'Increase in push force taken from damage and airblast', Status.REMOVED),
            (Kind.NEUTRAL, 'Holds a 4-shot clip and reloads its entire clip at once', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Alt-Fire to shove an opponent', Status.UNCHANGED),
            'Previously a downgrade. It should now better fulfill its intended role as a mid-range harassment tool.',
        ]),
        ('Sun-on-a-Stick', 'Melee', 'Sun-on-a-Stick', '', [
            (Kind.POSITIVE, 'Every third hit ignites the victim', Status.ADDED),
            (Kind.POSITIVE, '100% critical hits vs burning players', Status.UNCHANGED),
            (Kind.POSITIVE, '25% fire resistance while active', Status.UNCHANGED),
            (Kind.NEGATIVE, '-25% damage penalty', Status.UNCHANGED),
            'Scout\'s bats rarely compete with his Scattergun, and this one relied on having a friendly Pyro around. The third-hit ignition mechanic helps it stand on its own.',
        ]),
        ('Winger', 'Secondary', 'Winger', '', [
            (Kind.POSITIVE, '100% fall damage resistance while equipped', Status.ADDED),
            (Kind.POSITIVE, '+15% damage bonus', Status.UNCHANGED),
            (Kind.POSITIVE, '+25% jump height while active', Status.UNCHANGED),
            (Kind.NEGATIVE, '-60% clip size', Status.UNCHANGED),
            'Previously underwhelming. Fall damage immunity reinforces its role as a mobility-oriented secondary.',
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
            'The Air Strike encourages rocket jumping but punishes it through self-damage. Reducing that cost makes dive-bombing more viable.',
        ]),
        base_jumper,
        panic_attack,
        ('Righteous Bison', 'Secondary', 'Righteous_Bison', '', [
            (Kind.POSITIVE, '+70% projectile speed', Status.ADDED),
            (Kind.POSITIVE, 'Does not require ammo', Status.UNCHANGED),
            (Kind.POSITIVE, 'Projectile penetrates enemy targets', Status.UNCHANGED),
            (Kind.POSITIVE, 'Projectile cannot be deflected', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Deals only 20% damage to buildings', Status.UNCHANGED),
            'Vanilla Bison is hot trash. Now you might actually hit something.',
        ]),
    ]),
    ('pyro', 'Pyro', '03', [
        ('Base health', 'Class', 'Pyro', '', [
            (Kind.POSITIVE, '+25 base health: 200 HP', Status.ADDED),
            'Pyro is relatively weak for a class that excels at close range.\nSome extra survivability should help.',
        ]),
        ('Backburner', 'Primary', 'Backburner', '', [
            (Kind.POSITIVE, '100% critical hits from behind', Status.UNCHANGED),
            (Kind.NEGATIVE, '+150% airblast cost', Status.REMOVED),
            (Kind.NEGATIVE, '+100% airblast cost', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'The vanilla version allows just four airblasts with a full ammo reserve. Bumping that up to five.',
        ]),
        ('Degreaser', 'Primary', 'Degreaser', '', [
            (Kind.POSITIVE, '+60% faster switch-to speed', Status.UNCHANGED),
            (Kind.POSITIVE, '+30% faster switch-from speed', Status.UNCHANGED),
            (Kind.NEGATIVE, '+25% airblast cost', Status.REMOVED),
            (Kind.NEGATIVE, '-66% afterburn damage', Status.UNCHANGED),
            'The general weapon switching speed buff undermined its main advantage. Removing the extra airblast cost should make it more competitive.',
        ]),
        ('Detonator', 'Secondary', 'Detonator', '', [
            (Kind.POSITIVE, '100% mini-crits vs burning players', Status.UNCHANGED),
            (Kind.NEGATIVE, '+50% damage to self', Status.REMOVED),
            (Kind.NEGATIVE, '-50% afterburn duration', Status.ADDED),
            (Kind.NEGATIVE, '-25% damage penalty', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Alt-Fire: Detonate flare. This weapon reloads automatically when not active', Status.UNCHANGED),
            'A staple of combo Pyro. Reducing self-damage encourages mobility, while shorter afterburn discourages spam.',
        ]),
        ('Fire Axe', 'Melee', 'Fire_Axe', '', [
            (Kind.POSITIVE, '+15% jump height while active', Status.ADDED),
            (Kind.POSITIVE, '+50% primary reserve ammo while equipped', Status.ADDED),
            'The reserve ammo bonus already makes the Fire Axe a decent choice. The extra jump height is a little something on top.',
        ]),
        ('Gas Passer', 'Secondary', 'Gas_Passer', '', [
            (Kind.POSITIVE, 'Dealing damage also charges the gas meter', Status.UNCHANGED),
            (Kind.POSITIVE, 'Gas-covered enemies ignite when damaged, including enemy Pyros', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Meter charges in 60 seconds', Status.REMOVED),
            (Kind.NEGATIVE, 'Meter charges in 20 seconds', Status.ADDED),
            (Kind.NEGATIVE, 'Gas meter starts empty and cannot be filled at a resupply cabinet', Status.UNCHANGED),
            'A 60-second cooldown is hard to justify given how underwhelming its effects are.',
        ]),
        ('Homewrecker & Maul', 'Melee', 'Homewrecker', '', [
            (Kind.POSITIVE, 'Damage removes Sappers', Status.REMOVED),
            (Kind.POSITIVE, 'While active: 50% less damage and 40% less knockback from Sentries', Status.ADDED),
            (Kind.POSITIVE, '+100% damage vs buildings', Status.UNCHANGED),
            (Kind.NEGATIVE, '-30% primary reserve ammo', Status.ADDED),
            (Kind.NEGATIVE, '-25% damage vs players', Status.UNCHANGED),
            'These changes refocus the Homewrecker on its intended role: destroying enemy buildings.',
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
            'The lack of airblast encouraged defensive play and flare spam to build Mmmph. These changes should make the Phlog a more well-rounded flamethrower.',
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
            'Less obnoxious knockback, less obnoxious spam.',
        ]),
        ('Sharpened Volcano Fragment', 'Melee', 'Sharpened_Volcano_Fragment', '', [
            (Kind.POSITIVE, 'Missing health increases direct melee damage up to +50%', Status.ADDED),
            (Kind.POSITIVE, 'While held, gain +10% / +25% / +30% / +40% movement speed below 80% / 60% / 40% / 20% health', Status.ADDED),
            (Kind.POSITIVE, 'On Hit: target is engulfed in flames', Status.UNCHANGED),
            (Kind.NEGATIVE, '-20% damage penalty', Status.UNCHANGED),
            'The vanilla version is underwhelming. Making it a pre-nerf Equalizer-lite should be interesting.',
        ]),
        ('Thermal Thruster', 'Secondary', 'Thermal_Thruster', '', [
            (Kind.POSITIVE, 'Launches the Pyro in the direction aimed', Status.UNCHANGED),
            (Kind.POSITIVE, 'Deal 3x falling damage to enemies landed on', Status.UNCHANGED),
            (Kind.POSITIVE, 'Push enemies back when landing', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Extra deploy and holster delays', Status.REMOVED),
            'Draw and holster delays made an already situational weapon unnecessarily clunky to use.',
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
            'These gave Demoknight a little too much.\nTrading the movement speed bonus for extra melee damage tones them down.',
        ]),
        ('Claidheamh Mòr', 'Melee', 'Claidheamh_M%C3%B2r', '', [
            (Kind.POSITIVE, 'This weapon has a large melee range', Status.UNCHANGED),
            (Kind.POSITIVE, '0.5 sec increase in charge duration while active', Status.UNCHANGED),
            (Kind.POSITIVE, 'Melee kills refill 25% of your charge meter', Status.UNCHANGED),
            (Kind.NEGATIVE, '15% damage vulnerability while active', Status.REMOVED),
            (Kind.NEGATIVE, 'Deploys and holsters slower', Status.REMOVED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'Arguably the weakest of the swords.\nRemoving the damage vulnerability should make it a more attractive alternative.',
        ]),
        ('Eyelander & reskins', 'Melee', 'Eyelander', '', [
            (Kind.POSITIVE, 'Gives increased speed and health with every head you take', Status.REMOVED),
            (Kind.POSITIVE, 'On Hit: Gain a speed boost for 3 seconds', Status.ADDED),
            (Kind.POSITIVE, 'This weapon has a large melee range', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Deploys and holsters slower', Status.REMOVED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            (Kind.NEGATIVE, '-25 max health on wearer', Status.UNCHANGED),
            'The Eyelander snowballs too easily.\nReplacing the head counter with a temporary speed boost that makes nearly as fast as scout is both strong and removes the insentive to play cautiously.',
        ]),
        ('Loch-n-Load', 'Primary', 'Loch-n-Load', 'blast radius', [
            (Kind.POSITIVE, '+20% damage vs buildings', Status.REMOVED),
            (Kind.POSITIVE, '+25% projectile speed', Status.UNCHANGED),
            (Kind.NEGATIVE, '-25% clip size', Status.REMOVED),
            (Kind.NEGATIVE, '-20% reload speed', Status.ADDED),
            (Kind.NEGATIVE, '-25% explosion radius', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Launched bombs shatter on surfaces', Status.UNCHANGED),
            'The reduced clip size held this weapon back. Trading that penalty and the bonus building damage for a slower reload should make it a more balanced alternative.',
        ]),
        ('Ullapool Caber', 'Melee', 'Ullapool_Caber', '', [
            (Kind.POSITIVE, 'Explosive direct hits deal base damage equal to current health, minimum 100', Status.ADDED),
            (Kind.POSITIVE, 'Non-Caber kills recharge the explosion', Status.ADDED),
            (Kind.NEGATIVE, 'This weapon deploys 100% slower', Status.REMOVED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Splash and self-damage remain; the direct target takes no bonus explosion damage', Status.ADDED),
            'The vanilla Caber costs health, fails to reliably one-shot light classes, and becomes a glorified stick after exploding. Tying its explosive damage to Demoman\'s current health introduces a meaningful trade-off, while recharging it through kills makes it less cumbersome to use.',
        ]),
    ]),
    ('heavy', 'Heavy', '05', [
        ('Buffalo Steak Sandvich', 'Secondary', 'Buffalo_Steak_Sandvich', '', [
            (Kind.NEGATIVE, '+20% damage vulnerability while active', Status.REMOVED),
            (Kind.NEUTRAL, 'After consuming, move speed is increased, attacks mini-crit, and the player may only use melee weapons. Lasts 16 seconds. Alt-fire: Share with a friend (Medium Health Kit) Who needs bread?', Status.UNCHANGED),
            'A Heavy with his melee out is one of the easiest threats to avoid. At least he should survive a little longer now.',
        ]),
        ('Dalokohs Bar & Fishcake', 'Secondary', 'Dalokohs_Bar', '', [
            (Kind.POSITIVE, '-50% eating time', Status.ADDED),
            (Kind.POSITIVE, 'Adds +50 max health for 30 seconds', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Eat to gain up to 100 health. Alt-fire: Share chocolate with a friend (Small Health Kit)', Status.UNCHANGED),
            'Maintaining the health bonus meant spending 4.3 seconds eating every 30 seconds. That\'s a lot of eating.',
        ]),
        ('Eviction Notice', 'Melee', 'Eviction_Notice', '', [
            (Kind.POSITIVE, '+40% faster firing speed', Status.UNCHANGED),
            (Kind.POSITIVE, 'On Hit: Gain a speed boost', Status.UNCHANGED),
            (Kind.POSITIVE, '+15% faster move speed on wearer', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Maximum health is drained while item is active', Status.REMOVED),
            (Kind.NEGATIVE, 'Marked-for-Death while active and briefly after holstering', Status.ADDED),
            (Kind.NEGATIVE, '-60% damage penalty', Status.UNCHANGED),
            'Health drain is buggy. Marked for Death did the job just fine.',
        ]),
        ('Fists of Steel', 'Melee', 'Fists_of_Steel', '', [
            (Kind.POSITIVE, '-40% damage from ranged sources while active', Status.UNCHANGED),
            (Kind.NEGATIVE, '-40% maximum overheal on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-100% maximum overheal on wearer', Status.ADDED),
            (Kind.NEGATIVE, '+100% damage from melee sources while active', Status.UNCHANGED),
            (Kind.NEGATIVE, '-40% health from healers', Status.UNCHANGED),
            (Kind.NEGATIVE, '100% slower holster speed', Status.UNCHANGED),
            'Heavy is already tanky. Combining this weapon\'s damage resistance with overheal was a bit much.',
        ]),
        ('Gloves of Running Urgently & reskins', 'Melee', 'Gloves_of_Running_Urgently', '', [
            (Kind.POSITIVE, '+30% faster move speed on wearer', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Maximum health is drained while item is active', Status.REMOVED),
            (Kind.NEGATIVE, 'Marked-for-Death while active and briefly after holstering', Status.ADDED),
            (Kind.NEGATIVE, 'This weapon holsters 50% slower', Status.UNCHANGED),
            'Health drain is buggy. Marked for Death did the job just fine.',
        ]),
        ('Natascha', 'Primary', 'Natascha', '', [
            (Kind.POSITIVE, '+15% movement speed while active', Status.ADDED),
            (Kind.POSITIVE, 'On hit: slows target', Status.REMOVED),
            (Kind.POSITIVE, '20% damage resistance when below 50% health and spun up', Status.REMOVED),
            (Kind.NEGATIVE, '-25% damage penalty', Status.UNCHANGED),
            (Kind.NEGATIVE, '30% slower spin-up time', Status.UNCHANGED),
            'Instead of slowing everyone else down, let\'s make Heavy more nimble.',
        ]),
        panic_attack,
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
            'A bad weapon that arbitrarily screws over Medics and Spies.\nTurning it into a spam weapon to tickle enemies with when you\'re bored.',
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
            'Should not exist. Making it costly enough that people think twice before using it.',
        ]),
        ('Southern Hospitality', 'Melee', 'Southern_Hospitality', '', [
            (Kind.POSITIVE, 'On hit: Knocks enemies away', Status.ADDED),
            (Kind.POSITIVE, 'On Hit: Bleed for 5 seconds', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% fire damage vulnerability on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-10 max health', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'Knockback should help establish it as a defensive weapon.\nReplacing the fire vulnerability with a more universally applicable health penalty.',
        ]),
        ('Wrangler & reskins', 'Secondary', 'Wrangler', '', [
            (Kind.POSITIVE, 'Sentry shield absorbs 66% of incoming damage', Status.REMOVED),
            (Kind.POSITIVE, 'Sentry shield absorbs 35% of incoming damage', Status.ADDED),
            (Kind.POSITIVE, 'While active: 50% resistance to Sentry Gun damage', Status.ADDED),
            (Kind.NEGATIVE, 'While active: lose 8 health per second, stopping at 1 HP', Status.ADDED),
            (Kind.NEUTRAL, 'Take manual control of your Sentry Gun. The shield also reduces incoming repairs. Sentries are disabled for 3 seconds after becoming unwrangled.', Status.UNCHANGED),
            'The vanilla version is way overtuned. These changes refocus it as a Sentry-jumping and sniping tool rather than a stalling one.',
        ]),
    ]),
    ('medic', 'Medic', '07', [
        ('Syringe guns', 'Primary', 'Syringe_Gun', '', [
            (Kind.POSITIVE, '+40% projectile speed', Status.ADDED),
            (Kind.POSITIVE, 'Syringes heal teammates for 6 health on hit', Status.ADDED),
            (Kind.NEUTRAL, 'This weapon reloads automatically when not active', Status.ADDED),
            (Kind.NEUTRAL, 'Applies to all Syringe guns', Status.UNCHANGED),
            'Faster syringes are easier to land and give Medic another way to support teammates.',
        ]),
        ("Crusader's Crossbow", 'Primary', 'Crusader%27s_Crossbow', '', [
            (Kind.NEGATIVE, '+35% deploy time', Status.ADDED),
            (Kind.NEGATIVE, '-75% max primary ammo on wearer', Status.REMOVED),
            (Kind.NEGATIVE, '-93% max primary ammo on wearer', Status.ADDED),
            (Kind.NEGATIVE, 'No headshots', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Fires special bolts that heal teammates and deals damage based on distance traveled. This weapon reloads automatically when not active', Status.UNCHANGED),
            'Easily the best Medic primary. Making it a little more situational.',
        ]),
        ('Übersaw', 'Melee', '%C3%9Cbersaw', '', [
            (Kind.POSITIVE, 'On Hit: Add 25% ÜberCharge', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.REMOVED),
            (Kind.NEGATIVE, '30% slower firing speed', Status.ADDED),
            'The best melee by far. A little nerf was in order.',
        ]),
        ('Vaccinator', 'Secondary', 'Vaccinator', '', [
            (Kind.POSITIVE, '+67% ÜberCharge rate', Status.REMOVED),
            (Kind.POSITIVE, 'Press your reload key to cycle through resist types. While healing, provides you and your target with a constant 10% resistance to the selected damage type', Status.UNCHANGED),
            (Kind.NEGATIVE, '-66% Overheal build rate', Status.UNCHANGED),
            (Kind.NEGATIVE, '-33% ÜberCharge rate on Overhealed patients', Status.UNCHANGED),
            (Kind.NEUTRAL, 'ÜberCharge provides a 2.5 second resistance bubble that blocks 75% base damage and 100% crit damage of the selected type to the Medic and Patient', Status.UNCHANGED),
            'Should not exist.\nA slower ÜberCharge rate should make it horrible less often.',
        ]),
        ('Vita-Saw', 'Melee', 'Vita-Saw', '', [
            (Kind.POSITIVE, 'Collect the organs of people you hit', Status.REMOVED),
            (Kind.POSITIVE, 'A percentage of your ÜberCharge is retained on death based on organs harvested, up to 60%', Status.REMOVED),
            (Kind.POSITIVE, 'Spawn with 40% ÜberCharge', Status.ADDED),
            (Kind.NEGATIVE, "Replacing the Vita-Saw with another melee weapon empties the Medigun's charge.", Status.ADDED),
            (Kind.NEGATIVE, '-10 max health on wearer', Status.UNCHANGED),
            'The organ mechanic is interesting, but the reward is underwhelming.\nTrading immediate survivability for a head start on your next ÜberCharge seems more interesting.',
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
            'Vanilla quickscopes one-shot light classes. Requiring some charge seems healthier. The reduced ammo reserve encourages Snipers to relocate more often.',
        ]),
        ('Bushwacka', 'Melee', 'Bushwacka', '', [
            (Kind.POSITIVE, 'Crits whenever it would normally mini-crit', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% damage vulnerability while active', Status.REMOVED),
            (Kind.NEGATIVE, '-15 maximum health on wearer', Status.ADDED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'Trading conditional damage vulnerability for a flat health penalty.',
        ]),
        ("Cleaner's Carbine", 'Secondary', 'Cleaner%27s_Carbine', '', [
            (Kind.POSITIVE, 'Secondary fire when charged grants mini-crits for 8 seconds', Status.REMOVED),
            (Kind.POSITIVE, 'Dealing damage fills charge meter', Status.REMOVED),
            (Kind.POSITIVE, 'Crits whenever it would normally mini-crit', Status.ADDED),
            (Kind.NEGATIVE, '25% slower firing speed', Status.REMOVED),
            (Kind.NEGATIVE, '35% slower firing speed', Status.ADDED),
            (Kind.NEGATIVE, '-20% clip size', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'The vanilla charge mechanic was a nothingburger. Turning it into a proper combo weapon.',
        ]),
        ('Cozy Camper', 'Secondary', 'Cozy_Camper', '', [
            (Kind.POSITIVE, 'No flinching when aiming and fully charged', Status.REMOVED),
            (Kind.POSITIVE, '+4 health regenerated per second on wearer', Status.UNCHANGED),
            (Kind.POSITIVE, 'Knockback reduced by 20% when aiming', Status.UNCHANGED),
            'Flinch immunity was a bit much on top of its other bonuses. Moving it to Darwin\'s Danger Shield.',
        ]),
        ("Darwin's Danger Shield", 'Secondary', 'Darwin%27s_Danger_Shield', '', [
            (Kind.POSITIVE, 'No flinching when aiming and fully charged', Status.ADDED),
            (Kind.POSITIVE, '+50% fire damage resistance on wearer', Status.REMOVED),
            (Kind.POSITIVE, 'Immune to the effects of afterburn', Status.REMOVED),
            'Unlocks that specifically counter one class are bad design. Replacing the fire resistance and afterburn immunity with flinch immunity when fully charged.',
        ]),
        ('Huntsman', 'Primary', 'Huntsman', '', [
            (Kind.POSITIVE, '+15% arrow speed', Status.ADDED),
            (Kind.NEGATIVE, '9 maximum arrows', Status.ADDED),
            (Kind.NEGATIVE, 'Full crits become mini-crits except during Kritzkrieg', Status.ADDED),
            'The Huntsman is inconsistent. Faster arrows should help with that, while the damage reduction brings it more in line with the other Sniper primaries.',
        ]),
        ('Jarate & reskins', 'Secondary', 'Jarate', '', [
            (Kind.POSITIVE, 'Extinguishing teammates reduces cooldown by -20%', Status.UNCHANGED),
            (Kind.NEGATIVE, '-5% movement speed while equipped', Status.ADDED),
            (Kind.NEGATIVE, 'Does not refill at resupply cabinets', Status.ADDED),
            (Kind.NEUTRAL, 'Coated enemies take mini-crits Can be used to extinguish fires', Status.UNCHANGED),
            'No more resupply spam.\nThe movement speed penalty gives would-be Bushwacka victims a better chance of getting away.',
        ]),
        ('Razorback', 'Secondary', 'Razorback', '', [
            (Kind.POSITIVE, 'Blocks a single backstab attempt', Status.UNCHANGED),
            (Kind.NEGATIVE, '-40 maximum health (85 base HP)', Status.ADDED),
            (Kind.NEGATIVE, '-100% maximum overheal on wearer', Status.UNCHANGED),
            'Unlocks that specifically counter one class are bad design. If a Sniper wants backstab protection, Spies should at least be able to gun them down like a dog.',
        ]),
        ('The Classic', 'Primary', 'Classic', '', [
            (Kind.POSITIVE, 'Charge and fire shots independent of zoom', Status.UNCHANGED),
            (Kind.NEGATIVE, '-10% damage on body shot', Status.REMOVED),
            (Kind.NEGATIVE, 'No headshots unless fully charged', Status.UNCHANGED),
            'A bodyshot damage penalty on an already niche weapon seems unnecessary.',
        ]),
        ("Tribalman's Shiv", 'Melee', 'Tribalman%27s_Shiv', '', [
            (Kind.POSITIVE, 'On hit: Knocks enemies away', Status.ADDED),
            (Kind.POSITIVE, 'On Hit: Bleed for 6 seconds', Status.UNCHANGED),
            (Kind.NEGATIVE, '-50% damage penalty', Status.UNCHANGED),
            'Helping it fulfill its intended role as a defensive weapon.',
        ]),
    ]),
    ('spy', 'Spy', '09', [
        ('Knives', 'Melee', 'Knife', '', [
            (Kind.NEGATIVE, '-5% movement speed while active, unless disguised or cloaked', Status.ADDED),
            (Kind.NEUTRAL, 'Applies to all Knives', Status.UNCHANGED),
            'Spy gets a lot of free stuff in this mod. Making undisguised trickstabbing a little harder.',
        ]),
        ('Sappers', 'Building', 'Sapper', '', [
            (Kind.POSITIVE, 'Holding a sapper while disguised lets you walk at base movement speed', Status.ADDED),
            (Kind.NEUTRAL, 'Applies to all Sappers', Status.UNCHANGED),
            'Spy needs a way to move at his normal speed without dropping his disguise. This is it.',
        ]),
        ('Ambassador', 'Primary', 'Ambassador', '', [
            (Kind.POSITIVE, 'Critical damage has a minimum of 70 before resistance', Status.ADDED),
            (Kind.POSITIVE, 'Crits on headshot', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Critical damage is affected by range', Status.UNCHANGED),
            (Kind.NEGATIVE, '-15% damage penalty', Status.UNCHANGED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'The critical damage falloff nerf was too harsh. Two critical headshots should now be enough to kill light classes, even at the minimum damage.',
        ]),
        ('Dead Ringer', 'PDA', 'Dead_Ringer', '', [
            (Kind.POSITIVE, '+50% cloak regen rate', Status.UNCHANGED),
            (Kind.POSITIVE, '+40% cloak duration', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Deploy time increased, 0.8 seconds before feign death is active', Status.ADDED),
            (Kind.NEGATIVE, '-50% cloak meter when Feign Death is activated', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Cloak Type: Feign Death. Leave a fake corpse on taking damage and temporarily gain invisibility, speed and damage resistance', Status.UNCHANGED),
            'The vanilla version is a get-out-of-jail-free card. Now you have to think ahead.',
        ]),
        ('Diamondback', 'Primary', 'Diamondback', 'heal healing', [
            (Kind.POSITIVE, 'Gives one guaranteed critical hit for each building destroyed with your sapper attached or backstab kill', Status.REMOVED),
            (Kind.POSITIVE, 'Restore 10 HP on hit and 50 HP on kills, capped at maximum health', Status.ADDED),
            (Kind.NEGATIVE, '6 base reserve ammo', Status.ADDED),
            (Kind.NEGATIVE, '-15% damage penalty', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'The vanilla version is a win-more weapon. Turning it into a survival tool for when things go wrong.',
        ]),
        ('Enforcer', 'Primary', 'Enforcer', '', [
            (Kind.POSITIVE, 'Attacks pierce damage resistance effects and bonuses', Status.REMOVED),
            (Kind.POSITIVE, 'On Hit: Marks one target for death', Status.ADDED),
            (Kind.POSITIVE, '+20% damage bonus while disguised', Status.UNCHANGED),
            (Kind.NEGATIVE, 'Clip size is 2 and reserve ammo is 3', Status.ADDED),
            (Kind.NEGATIVE, '20% slower firing speed', Status.UNCHANGED),
            (Kind.NEGATIVE, 'No random critical hits', Status.UNCHANGED),
            'The vanilla version is too niche. Giving it a new role as a support weapon.',
        ]),
        ('Invisibility Watch', 'PDA', 'Invis_Watch', '', [
            (Kind.POSITIVE, '+20% movement speed while cloaked', Status.ADDED),
            (Kind.NEUTRAL, 'Alt-Fire: Turn invisible. Cannot attack while invisible. Bumping in to enemies will make you slightly visible to enemies', Status.UNCHANGED),
            'The weakest of the watches. Giving it a mobility focus so it can eat the Dead Ringer\'s lunch.',
        ]),
        ('Red-Tape Recorder', 'Building', 'Red-Tape_Recorder', '', [
            (Kind.POSITIVE, 'Reverses enemy building construction', Status.REMOVED),
            (Kind.POSITIVE, 'Takes an extra Wrench swing to remove', Status.ADDED),
            (Kind.POSITIVE, 'Disables buildings for up to 20 seconds', Status.ADDED),
            (Kind.NEGATIVE, '-100% sapper damage penalty', Status.UNCHANGED),
            (Kind.NEUTRAL, 'Does not damage or downgrade buildings', Status.ADDED),
            'The downgrade mechanic is weak and buggy. Turning it into a dedicated Engineer harassment tool.',
        ]),
        ('Your Eternal Reward & Wanga Prick', 'Melee', 'Your_Eternal_Reward', '', [
            (Kind.POSITIVE, 'Upon a successful backstab against a human target, you rapidly disguise as your victim', Status.UNCHANGED),
            (Kind.POSITIVE, 'Silent Killer: No attack noise from backstabs', Status.UNCHANGED),
            (Kind.NEGATIVE, '+33% cloak drain rate', Status.REMOVED),
            (Kind.NEGATIVE, 'Normal disguises require (and consume) a full cloak meter', Status.UNCHANGED),
            'Needs a little love. The extra cloak drain was overkill.',
        ]),
    ]),
]
