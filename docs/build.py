"""Build the static balance guide. Run: python docs/build.py"""

from html import escape
from hashlib import md5
import json
from pathlib import Path
from urllib.parse import quote, unquote

from stats import ADDED, CLASSES, IGNORE_NEUTRAL, REMOVED, REPLACEMENTS, SEARCH_ALIASES, VANILLA_OVERRIDES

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
    added = list(ADDED[name])
    for kind, text in original:
        if kind == 'neutral' and any(fragment in text for fragment in IGNORE_NEUTRAL.get(wiki, [])):
            continue
        is_removed = any(fragment in text for fragment in removed)
        lines.append((kind, text, is_removed, is_removed))
        fragment = REPLACEMENTS.get(wiki, {}).get(text)
        if fragment is not None:
            matches = [pair for pair in added if pair[0] == kind and fragment in pair[1]]
            if not is_removed or len(matches) != 1:
                raise ValueError(f'{wiki}: invalid replacement for {text}')
            pair = matches[0]
            lines.append((kind, pair[1], False, True))
            added.remove(pair)
    lines.extend((kind, text, False, not text.startswith('Applies to ')) for kind, text in added)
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
    nav = ''.join(f'<a href="#{key}" class="class-link">{icon(key)}<span>{label}</span></a>' for key, label, _, _ in CLASSES)
    sections = []
    for key, label, number, entries in CLASSES:
        cards = []
        for name, slot, wiki in entries:
            stats = item_stats(name, wiki, vanilla)
            stat_html = ''.join(render_stat(*line) for line in stats)
            search_text = ' '.join([name, slot, SEARCH_ALIASES.get(name, '')] + [text for _, text, _, _ in stats]).lower()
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
    html = TEMPLATE.replace('<!--NAV-->', nav).replace('<!--SECTIONS-->', ''.join(sections))
    Path(__file__).with_name('index.html').write_text(html, encoding='utf-8', newline='\n')


TEMPLATE = '''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="description" content="A class-by-class guide to the TF2 Balance Mod's custom weapon and class changes.">
<meta name="theme-color" content="#242622"><title>TF2 Balance Mod — Balance Changes</title><link rel="stylesheet" href="style.css"><script src="app.js" defer></script></head>
<body><svg class="svg-defs" xmlns="http://www.w3.org/2000/svg" aria-hidden="true"><symbol id="icon-primary" viewBox="0 0 32 32"><path d="M4 13h20l4 4-4 3H14l-2 5H8l1-5H4zM7 10h14"/></symbol><symbol id="icon-secondary" viewBox="0 0 32 32"><path d="M5 11h20v7H15l-2 7H8l1-7H5zM19 11V8h5v3"/></symbol><symbol id="icon-melee" viewBox="0 0 32 32"><path d="m7 25 12-12M17 7l8 8M20 5l7 7-5 5-7-7zM5 23l4 4"/></symbol><symbol id="icon-class" viewBox="0 0 32 32"><path d="M12 5h8v7h7v8h-7v7h-8v-7H5v-8h7z"/></symbol><symbol id="icon-utility" viewBox="0 0 32 32"><circle cx="16" cy="16" r="9"/><path d="M16 3v5m0 16v5M3 16h5m16 0h5M16 11v5l4 3"/></symbol></svg>
<header class="topbar"><a class="brand" href="#top"><span class="brand-mark">✚</span><span>TF2 <b>BALANCE</b><small>COMMUNITY SERVER MOD</small></span></a><nav class="toplinks" aria-label="External links"><a href="https://wiki.teamfortress.com/wiki/Weapons">TF2 Wiki ↗</a><a href="https://github.com/Lcbx/tf2_balance_mod">GitHub ↗</a></nav></header>
<main id="top"><div class="page-layout"><div class="content"><div class="content-intro"><div><h1>Balance changes</h1><p>Type <b>!balance</b> in chat to see your loadout's changes.</p><p class="stat-legend"><span class="stat-positive">Positive</span> · <span class="stat-negative">Negative</span> · <s>Removed</s> · <strong>Mod change</strong></p></div><label class="search"><span aria-hidden="true">⌕</span><span class="sr-only">Search changes</span><input id="search" type="search" placeholder="Search changes" autocomplete="off"><kbd>/</kbd></label></div>
<nav class="class-nav" id="class-index" aria-label="Jump to a class"><a class="class-link all-link" href="#general"><span class="all-icon">✳</span><span>All Classes</span></a><!--NAV--></nav>
<section class="general-section" id="general"><div class="section-heading"><div class="heading-icon general-icon">✳</div><div><h2>All Classes</h2></div><span class="section-count">03 CHANGES</span></div><div class="general-grid"><article class="general-card"><span>01 / EQUIPMENT</span><h3>Stock melee & reskins</h3><p><strong class="stat-positive">+50% primary ammo (except Spy)</strong></p></article><article class="general-card"><span>02 / HANDLING</span><h3>Melee draw & holster</h3><p><strong class="stat-positive">Removed melee deployment speed penalties.</strong></p></article><article class="general-card"><span>03 / SERVER</span><h3>Weapon drops</h3><p><strong>Weapons no longer drop on death.</strong></p></article></div></section>
<p class="results" id="results" aria-live="polite" hidden></p><div id="classes"><!--SECTIONS--></div><p class="no-results" id="no-results" hidden>No matching changes. Try another search.</p></div></div></main>
<footer><div><a class="brand footer-brand" href="#top"><span class="brand-mark">✚</span><span>TF2 <b>BALANCE</b><small>COMMUNITY SERVER MOD</small></span></a><p>Images from the <a href="https://wiki.teamfortress.com/wiki/Weapons">Team Fortress Wiki</a>. Team Fortress 2 is a trademark of Valve Corporation. Not affiliated with Valve.</p></div><div class="footer-links"><a href="https://github.com/Lcbx/tf2_balance_mod">VIEW SOURCE ↗</a><a href="https://wiki.teamfortress.com/wiki/Weapons">TF2 WIKI ↗</a><a href="#top">BACK TO TOP ↑</a></div></footer></body></html>'''


if __name__ == '__main__':
    build()
