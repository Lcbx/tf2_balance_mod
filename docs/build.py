"""Build the static balance guide. Run: python docs/build.py"""

from html import escape
from hashlib import md5
import json
from pathlib import Path
from urllib.parse import quote, unquote

from stats import ADDED, IGNORE_NEUTRAL, REMOVED, VANILLA_OVERRIDES

# The descriptions are maintained against the balance plugins, not the vanilla
# item tooltips. Update these entries and rebuild when a plugin changes.
CLASSES = [
    ("scout", "Scout", "01", "Fast on your feet", [
        ("Baby Face's Blaster", "Primary", "No base movement speed penalty; original maximum boost speed. Double jumping is disabled.", "Baby_Face%27s_Blaster"),
        ("Shortstop", "Primary", "+30% reload speed. Removes the extra damage and airblast knockback while active.", "Shortstop"),
        ("Pretty Boy's Pocket Pistol", "Secondary", "Removes the firing speed bonus.", "Pretty_Boy%27s_Pocket_Pistol"),
    ]),
    ("soldier", "Soldier", "02", "Bring the firepower", [
        ("Righteous Bison", "Secondary", "+70% projectile speed.", "Righteous_Bison"),
        ("B.A.S.E. Jumper", "Secondary", "+10% movement speed while equipped.", "B.A.S.E._Jumper"),
    ]),
    ("pyro", "Pyro", "03", "Turn up the heat", [
        ("Base health", "Class", "+25 base health: 200 HP before equipment.", "Pyro"),
        ("Phlogistinator", "Primary", "Airblast is restored. Each blast costs 30% of your current Mmmph and +200% ammo. Use the weapon taunt to activate Mmmph.", "Phlogistinator"),
        ("Stock melee", "Melee", "+15% jump height while equipped, in addition to the shared primary reserve ammo bonus.", "Fire_Axe"),
        ("Scorch Shot", "Secondary", "−30% explosion radius. Removes direct-hit knockback.", "Scorch_Shot"),
        ("Homewrecker & Maul", "Melee", "−30% primary reserve ammo; cannot remove Sappers. While active, take 50% less damage and 40% less knockback from Sentries.", "Homewrecker"),
        ("Sharpened Volcano Fragment", "Melee", "Missing health increases direct melee damage up to +50%. While held, gain +10% / +25% / +30% / +40% movement speed below 80% / 60% / 40% / 20% health.", "Sharpened_Volcano_Fragment"),
    ]),
    ("demoman", "Demoman", "04", "Make an entrance", [
        ("Bootlegger & Ali Baba's Wee Booties", "Primary", "+10% melee damage; removes the shield-dependent speed bonus. Health bonus remains.", "Bootlegger"),
        ("Loch-n-Load", "Primary", "No building damage bonus or clip size penalty. −35% blast radius and −20% reload speed.", "Loch-n-Load"),
        ("B.A.S.E. Jumper", "Primary", "+10% movement speed while equipped.", "B.A.S.E._Jumper"),
        ("Eyelander & reskins", "Melee", "−5% movement speed while active. Head bonuses remain.", "Eyelander"),
        ("Ullapool Caber", "Melee", "An explosive direct hit deals base damage equal to current health, minimum 100. Splash and self-damage remain; the direct target takes no bonus explosion damage. Non-Caber kills recharge the explosion.", "Ullapool_Caber"),
    ]),
    ("heavy", "Heavy", "05", "More than a tank", [
        ("Base movement speed", "Class", "Base movement speed increased from 230 to 240 Hammer units per second.", "Heavy"),
        ("Dalokohs Bar & Fishcake", "Secondary", "Eating time is halved.", "Dalokohs_Bar"),
        ("Buffalo Steak Sandvich", "Secondary", "Removes the damage vulnerability penalty.", "Buffalo_Steak_Sandvich"),
        ("Gloves of Running Urgently & reskins", "Melee", "Replaces maximum health drain with Marked-for-Death while active and briefly after holstering.", "Gloves_of_Running_Urgently"),
        ("Eviction Notice", "Melee", "Replaces maximum health drain with Marked-for-Death while active and briefly after holstering.", "Eviction_Notice"),
    ]),
    ("engineer", "Engineer", "06", "Build a better plan", [
        ("Pomson 6000", "Primary", "No ÜberCharge or cloak drain, reloading, or random crits. −10% firing speed.", "Pomson_6000"),
        ("Wrangler & reskins", "Secondary", "Lose 8 health per second while active, stopping at 1 HP.", "Wrangler"),
        ("Short Circuit", "Secondary", "Maximum metal is capped at 65 while equipped.", "Short_Circuit"),
        ("Southern Hospitality", "Melee", "Replaces fire vulnerability with −10 max health. Melee hits knock enemies away and upward, briefly slowing victims not already knocked into the air. Bleed remains.", "Southern_Hospitality"),
    ]),
    ("medic", "Medic", "07", "A different prescription", [
        ("Crusader's Crossbow", "Primary", "+35% deploy time.", "Crusader%27s_Crossbow"),
        ("Syringe guns", "Primary", "Automatically reload from reserve after 1.3 seconds holstered.", "Syringe_Gun"),
        ("Vita-Saw", "Melee", "Spawn with 40% ÜberCharge instead of preserving charge with organs. Replacing the Vita-Saw with another melee weapon empties the Medigun's charge.", "Vita-Saw"),
        ("Vaccinator", "Secondary", "Removes the ÜberCharge build rate bonus. The overheal penalty remains.", "Vaccinator"),
    ]),
    ("sniper", "Sniper", "08", "Make every shot count", [
        ("Sniper rifles", "Primary", "−25% damage, 14 maximum reserve ammo before the stock melee bonus, +25% firing rate and +25% base charge rate. Shots leave tracers; Classic and Bazaar Bargain mechanics still apply.", "Sniper_Rifle"),
        ("Huntsman", "Primary", "+15% arrow speed and 9 maximum arrows before the stock melee bonus. Full crits become mini-crits except during Kritzkrieg.", "Huntsman"),
        ("Cleaner's Carbine", "Secondary", "Removes the CRIKEY meter; mini-crits become full crits.", "Cleaner%27s_Carbine"),
        ("Jarate & reskins", "Secondary", "−5% movement speed while equipped.", "Jarate"),
        ("Razorback", "Secondary", "−40 maximum health (85 base HP).", "Razorback"),
        ("Darwin's Danger Shield", "Secondary", "Replaces fire resistance and afterburn immunity with no flinch while aiming a fully charged sniper rifle.", "Darwin%27s_Danger_Shield"),
        ("Cozy Camper", "Secondary", "No longer prevents flinching while aiming a fully charged sniper rifle.", "Cozy_Camper"),
        ("Tribalman's Shiv", "Melee", "Melee hits knock enemies away and upward, briefly slowing victims not already knocked into the air. Bleed and the damage penalty remain.", "Tribalman%27s_Shiv"),
    ]),
    ("spy", "Spy", "09", "Work from the shadows", [
        ("Knives", "Melee", "−5% movement speed while active, unless disguised or cloaked.", "Knife"),
        ("Sappers", "Building", "Disguises as slower classes no longer slow you while holding a Sapper and uncloaked. Other speed modifiers still apply.", "Sapper"),
        ("Ambassador", "Primary", "Critical damage no longer falls off with distance.", "Ambassador"),
        ("Diamondback", "Primary", "No stored crits; 6 base reserve ammo. Restore 10 HP on eligible hits and 50 HP on kills, capped at maximum health.", "Diamondback"),
        ("Enforcer", "Primary", "Marks enemies for death on hit instead of piercing damage resistance. Clip size is 2 and reserve ammo is 3.", "Enforcer"),
        ("Your Eternal Reward & Wanga Prick", "Melee", "Removes the extra cloak drain penalty. Manual disguises still require and consume a full cloak meter.", "Your_Eternal_Reward"),
        ("Red-Tape Recorder", "Building", "Disables buildings for up to 20 seconds without damage or downgrades; takes an extra Wrench swing to remove.", "Red-Tape_Recorder"),
        ("Invisibility Watch", "PDA", "+20% movement speed while cloaked.", "Invis_Watch"),
        ("Dead Ringer", "PDA", "Deploy time increased to 0.8 seconds before feign readiness.", "Dead_Ringer"),
    ]),
]


CLASS_IMAGES = {
    'scout': 'Scout.png', 'soldier': 'Soldier.png', 'pyro': 'Pyro.png',
    'demoman': 'Demoman.png', 'heavy': 'Heavy.png', 'engineer': 'Engineer.png',
    'medic': 'Medic.png', 'sniper': 'Sniper.png', 'spy': 'Spy.png',
}


def wiki_image_url(filename):
    """MediaWiki stores original images under the MD5 hash of the filename."""
    digest = md5(filename.encode('utf-8'), usedforsecurity=False).hexdigest()
    return f'https://wiki.teamfortress.com/w/images/{digest[0]}/{digest[:2]}/{quote(filename)}'


def item_image(wiki):
    # These wiki file pages redirect to images with a different filename.
    overrides = {'Invis_Watch': 'Invisibility_Watch', 'Sapper': 'Electro_Sapper'}
    return f"Backpack_{overrides.get(wiki, unquote(wiki))}.png"


def image_path(filename):
    # Encode the filename so spaces and apostrophes work on GitHub Pages.
    return 'assets/wiki/' + quote(filename)


def icon(name):
    return f'<span class="class-icon" aria-hidden="true"><img src="{image_path(CLASS_IMAGES[name])}" alt="" onerror="this.hidden=true"><span>{name[0].upper()}</span></span>'


def item_stats(name, wiki, vanilla):
    """Merge the Wiki's original stats with reviewed mod changes."""
    original = VANILLA_OVERRIDES.get(wiki, vanilla.get(wiki, []))
    removed = REMOVED.get(wiki, [])
    for fragment in removed:
        if not any(fragment in text for _, text in original):
            raise ValueError(f'{wiki}: removed stat not found: {fragment}')
    lines = []
    for kind, text in original:
        if kind == 'neutral' and any(fragment in text for fragment in IGNORE_NEUTRAL.get(wiki, [])):
            continue
        is_removed = any(fragment in text for fragment in removed)
        lines.append((kind, text, is_removed, is_removed))
    lines.extend((kind, text, False, not text.startswith('Applies to ')) for kind, text in ADDED[name])
    # Keep the original order within each group, including struck-through stats.
    order = {'positive': 0, 'negative': 1, 'neutral': 2}
    return sorted(lines, key=lambda line: order[line[0]])


def render_stat(kind, text, removed, changed):
    content = escape(text)
    if removed:
        content = f'<s>{content}</s>'
    if changed:
        content = f'<strong>{content}</strong>'
    if removed:
        content = '<span class="sr-only">Removed: </span>' + content
    return f'<li class="stat stat-{kind}">{content}</li>'


def build():
    vanilla = json.loads(Path(__file__).with_name('wiki-stats.json').read_text(encoding='utf-8'))
    nav = ''.join(f'<a href="#{key}" class="class-link">{icon(key)}<span>{label}</span></a>' for key, label, _, _, _ in CLASSES)
    sections = []
    for key, label, number, tagline, entries in CLASSES:
        cards = []
        for name, slot, description, wiki in entries:
            stats = item_stats(name, wiki, vanilla)
            stat_html = ''.join(render_stat(*line) for line in stats)
            search_text = ' '.join([name, slot, description] + [text for _, text, _, _ in stats]).lower()
            url = 'https://wiki.teamfortress.com/wiki/' + quote(wiki, safe="%._-")
            artwork = CLASS_IMAGES[key] if slot == 'Class' else item_image(wiki)
            cards.append(f'''<article class="item" data-search="{escape(search_text, quote=True)}">
              <div class="item-mark" aria-hidden="true"><img src="{image_path(artwork)}" alt="" loading="lazy" onerror="this.hidden=true"><svg><use href="#icon-{slot.lower() if slot.lower() in ('primary', 'secondary', 'melee', 'class') else 'utility'}"></use></svg></div>
              <div class="item-copy"><div class="item-meta">{escape(slot)}</div><h3>{escape(name)}</h3><ul class="stats">{stat_html}</ul></div>
              <a class="wiki-link" href="{url}" target="_blank" rel="noopener noreferrer" aria-label="{escape(name, quote=True)} on the TF2 Wiki">↗</a>
            </article>''')
        sections.append(f'''<section class="class-section" id="{key}" aria-labelledby="{key}-title">
          <div class="section-heading"><div class="heading-icon">{icon(key)}</div><div><span class="eyebrow">CLASS {number}</span><h2 id="{key}-title">{escape(label)}</h2></div><span class="section-count">{len(entries):02} CHANGES</span></div>
          <div class="items">{''.join(cards)}</div></section>''')
    count = sum(len(c[-1]) for c in CLASSES)
    html = TEMPLATE.replace('<!--NAV-->', nav).replace('<!--SECTIONS-->', ''.join(sections)).replace('<!--COUNT-->', str(count))
    Path(__file__).with_name('index.html').write_text(html, encoding='utf-8', newline='\n')


TEMPLATE = '''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="description" content="A class-by-class guide to the TF2 Balance Mod's custom weapon and class changes.">
<meta name="theme-color" content="#242622"><title>TF2 Balance Mod — Balance Changes</title><link rel="stylesheet" href="style.css"><script src="app.js" defer></script></head>
<body><svg class="svg-defs" xmlns="http://www.w3.org/2000/svg" aria-hidden="true"><symbol id="icon-primary" viewBox="0 0 32 32"><path d="M4 13h20l4 4-4 3H14l-2 5H8l1-5H4zM7 10h14"/></symbol><symbol id="icon-secondary" viewBox="0 0 32 32"><path d="M5 11h20v7H15l-2 7H8l1-7H5zM19 11V8h5v3"/></symbol><symbol id="icon-melee" viewBox="0 0 32 32"><path d="m7 25 12-12M17 7l8 8M20 5l7 7-5 5-7-7zM5 23l4 4"/></symbol><symbol id="icon-class" viewBox="0 0 32 32"><path d="M12 5h8v7h7v8h-7v7h-8v-7H5v-8h7z"/></symbol><symbol id="icon-utility" viewBox="0 0 32 32"><circle cx="16" cy="16" r="9"/><path d="M16 3v5m0 16v5M3 16h5m16 0h5M16 11v5l4 3"/></symbol></svg>
<header class="topbar"><a class="brand" href="#top"><span class="brand-mark">✚</span><span>TF2 <b>BALANCE</b><small>COMMUNITY SERVER MOD</small></span></a><nav class="toplinks" aria-label="External links"><a href="https://wiki.teamfortress.com/wiki/Weapons">TF2 Wiki ↗</a><a href="https://github.com/Lcbx/tf2_balance_mod">GitHub ↗</a></nav></header>
<main id="top"><div class="page-layout"><div class="content"><div class="content-intro"><div><h1>Balance changes</h1><p>Type <b>!balance</b> in chat to see your loadout's changes.</p><p class="stat-legend"><span class="stat-positive">Positive</span> · <span class="stat-negative">Negative</span> · <s>Removed</s> · <strong>Mod change</strong></p></div><label class="search"><span aria-hidden="true">⌕</span><span class="sr-only">Search changes</span><input id="search" type="search" placeholder="Search changes" autocomplete="off"><kbd>/</kbd></label></div>
<nav class="class-nav" id="class-index" aria-label="Jump to a class"><a class="class-link all-link" href="#general"><span class="all-icon">✳</span><span>General</span></a><!--NAV--></nav>
<section class="general-section" id="general"><div class="section-heading"><div class="heading-icon general-icon">✳</div><div><h2>General</h2></div><span class="section-count">03 CHANGES</span></div><div class="general-grid"><article class="general-card"><span>01 / EQUIPMENT</span><h3>Stock melee & reskins</h3><p><strong class="stat-positive">+50% primary reserve ammo capacity while equipped, except for Spy.</strong> Refill at a cabinet or ammo pack to use the extra capacity.</p></article><article class="general-card"><span>02 / HANDLING</span><h3>Melee draw & holster</h3><p><strong>Removes melee deploy penalties and compensates for sword draw and holster delays while preserving extended reach.</strong></p></article><article class="general-card"><span>03 / SERVER</span><h3>Weapon drops</h3><p><strong>Weapons no longer drop on death.</strong></p></article></div></section>
<p class="results" id="results" aria-live="polite" hidden></p><div id="classes"><!--SECTIONS--></div><p class="no-results" id="no-results" hidden>No matching changes. Try another search.</p></div></div></main>
<footer><div><a class="brand footer-brand" href="#top"><span class="brand-mark">✚</span><span>TF2 <b>BALANCE</b><small>COMMUNITY SERVER MOD</small></span></a><p>Images from the <a href="https://wiki.teamfortress.com/wiki/Weapons">Team Fortress Wiki</a>. Team Fortress 2 is a trademark of Valve Corporation. Not affiliated with Valve.</p></div><div class="footer-links"><a href="https://github.com/Lcbx/tf2_balance_mod">VIEW SOURCE ↗</a><a href="https://wiki.teamfortress.com/wiki/Weapons">TF2 WIKI ↗</a><a href="#top">BACK TO TOP ↑</a></div></footer></body></html>'''


if __name__ == '__main__':
    build()
