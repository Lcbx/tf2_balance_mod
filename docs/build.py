"""Build the static balance guide. Run: python docs/build.py"""

from html import escape
from hashlib import md5
from pathlib import Path
from urllib.parse import quote, unquote

from stats import CLASSES, Status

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


def class_stat_image(name):
    return f'Leaderboard_class_{name}.png'


def card_image(key, slot, wiki):
    return class_stat_image(key) if slot == 'Class' else item_image(wiki)


def image_path(filename):
    # Encode the filename so spaces and apostrophes work on GitHub Pages.
    return 'assets/wiki/' + quote(filename)


def icon(name):
    return f'<span class="class-icon" aria-hidden="true"><img src="{image_path(CLASS_IMAGES[name])}" alt="" onerror="this.hidden=true"><span>{name[0].upper()}</span></span>'


def render_stat(kind, text, status):
    content = escape(text)
    if status is Status.REMOVED:
        content = f'<s>{content}</s>'
    if status is not Status.UNCHANGED:
        content = f'<strong>{content}</strong>'
    if status is Status.REMOVED:
        content = '<span class="sr-only">Removed: </span>' + content
    return f'<li class="stat stat-{kind.value}">{content}</li>'


def build():
    nav = ''.join(
        f'<a class="class-link all-link" href="#{key}"><span class="all-icon"><img src="assets/tf2_icon.svg" alt=""></span><span>{escape(label)}</span></a>'
        if key == 'general' else
        f'<a href="#{key}" class="class-link">{icon(key)}<span>{escape(label)}</span></a>'
        for key, label, _, _ in CLASSES
    )
    general = ''
    sections = []
    for key, label, number, entries in CLASSES:
        cards = []
        for index, (name, slot, wiki, aliases, stats) in enumerate(entries, 1):
            attributes, explanation = stats[:-1], stats[-1]
            stat_html = ''.join(render_stat(*line) for line in attributes)
            search_text = ' '.join([name, slot, aliases] + [text for _, text, _ in attributes]).lower()
            if key == 'general':
                cards.append(f'''<article class="general-card" data-search="{escape(search_text, quote=True)}"><details class="change-details"><summary><span>{index:02} / {escape(slot.upper())}</span><h3>{escape(name)}</h3><ul class="stats">{stat_html}</ul><span class="expand-indicator" aria-hidden="true"></span></summary><div class="explanation"><p>{escape(explanation)}</p></div></details></article>''')
                continue
            url = 'https://wiki.teamfortress.com/wiki/' + quote(wiki, safe="%._-")
            artwork = card_image(key, slot, wiki)
            cards.append(f'''<article class="item" data-search="{escape(search_text, quote=True)}">
              <details class="change-details"><summary class="item-summary">
              <div class="item-mark{' item-mark-class' if slot == 'Class' else ''}" aria-hidden="true"><img src="{image_path(artwork)}" alt="" loading="lazy" onerror="this.hidden=true"><svg><use href="#icon-{slot.lower() if slot.lower() in ('primary', 'secondary', 'melee', 'class') else 'utility'}"></use></svg></div>
              <div class="item-copy"><div class="item-meta">{escape(slot)}</div><h3>{escape(name)}</h3><ul class="stats">{stat_html}</ul><span class="expand-indicator" aria-hidden="true"></span></div></summary>
              <div class="explanation"><p>{escape(explanation)}</p></div></details>
              <a class="wiki-link" href="{url}" target="_blank" rel="noopener noreferrer" aria-label="{escape(name, quote=True)} on the TF2 Wiki">↗</a>
            </article>''')
        if key == 'general':
            general = f'''<section class="general-section" id="general" aria-labelledby="general-title"><div class="section-heading"><div class="heading-icon general-icon"><img src="assets/tf2_icon.svg" alt=""></div><div><h2 id="general-title">{escape(label)}</h2></div><span class="section-count">{len(entries):02} CHANGES</span></div><div class="general-grid">{''.join(cards)}</div></section>'''
            continue
        sections.append(f'''<section class="class-section" id="{key}" aria-labelledby="{key}-title">
          <div class="section-heading"><div class="heading-icon">{icon(key)}</div><div><span class="eyebrow">CLASS {number}</span><h2 id="{key}-title">{escape(label)}</h2></div><span class="section-count">{len(entries):02} CHANGES</span></div>
          <div class="items">{''.join(cards)}</div></section>''')
    html = TEMPLATE.replace('<!--NAV-->', nav).replace('<!--GENERAL-->', general).replace('<!--SECTIONS-->', ''.join(sections))
    Path(__file__).with_name('index.html').write_text(html, encoding='utf-8', newline='\n')


TEMPLATE = '''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="description" content="A class-by-class guide to the TF2 Balance Mod's custom weapon and class changes.">
<meta name="theme-color" content="#242622"><title>TF2 Balance Mod — Balance Changes</title><link rel="stylesheet" href="style.css"><script src="app.js" defer></script></head>
<body><svg class="svg-defs" xmlns="http://www.w3.org/2000/svg" aria-hidden="true"><symbol id="icon-primary" viewBox="0 0 32 32"><path d="M4 13h20l4 4-4 3H14l-2 5H8l1-5H4zM7 10h14"/></symbol><symbol id="icon-secondary" viewBox="0 0 32 32"><path d="M5 11h20v7H15l-2 7H8l1-7H5zM19 11V8h5v3"/></symbol><symbol id="icon-melee" viewBox="0 0 32 32"><path d="m7 25 12-12M17 7l8 8M20 5l7 7-5 5-7-7zM5 23l4 4"/></symbol><symbol id="icon-class" viewBox="0 0 32 32"><path d="M12 5h8v7h7v8h-7v7h-8v-7H5v-8h7z"/></symbol><symbol id="icon-utility" viewBox="0 0 32 32"><circle cx="16" cy="16" r="9"/><path d="M16 3v5m0 16v5M3 16h5m16 0h5M16 11v5l4 3"/></symbol></svg>
<svg class="svg-defs" xmlns="http://www.w3.org/2000/svg" aria-hidden="true"><symbol id="icon-github" viewBox="0 0 16 16"><path d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38l-.01-1.49c-2.23.48-2.69-.94-2.69-.94-.36-.92-.89-1.16-.89-1.16-.73-.5.06-.49.06-.49.8.06 1.22.82 1.22.82.71 1.21 1.87.86 2.33.66.07-.52.28-.86.51-1.06-1.78-.2-3.64-.89-3.64-3.95 0-.88.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82A7.65 7.65 0 0 1 8 4.88c.68 0 1.36.09 2 .27 1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48l-.01 2.18c0 .21.15.46.55.38A8.01 8.01 0 0 0 16 8c0-4.42-3.58-8-8-8Z"/></symbol></svg>
<header class="topbar"><a class="brand" href="#top"><img class="header-logo" src="assets/tf2_shiny_icon_transparent.svg" alt=""><span>TF2 <b>BALANCE</b><small>OPEN SOURCE SERVER MOD</small></span></a><nav class="toplinks" aria-label="External links"><a href="https://wiki.teamfortress.com/wiki/Weapons">TF2 Wiki ↗</a><a class="github-link" href="https://github.com/Lcbx/tf2_balance_mod"><svg aria-hidden="true"><use href="#icon-github"></use></svg>GitHub ↗</a></nav></header>
<main id="top"><div class="page-layout"><div class="content"><div class="content-intro"><div><h1>Balance changes</h1><p><b>Tip:</b> Type <b>!balance</b> in chat to see your loadout's changes.</p><p class="stat-legend"><span class="stat-positive">Positive</span> · <span class="stat-negative">Negative</span> · <s>Removed</s> · Changes in <strong>bold</strong> · <span class="legend-explanation">Explanation <span class="expand-indicator" aria-hidden="true"></span></span></p></div><label class="search"><span aria-hidden="true">⌕</span><span class="sr-only">Search changes</span><input id="search" type="search" placeholder="Search changes" autocomplete="off"><kbd>/</kbd></label></div>
<nav class="class-nav" id="class-index" aria-label="Jump to a class"><!--NAV--></nav>
<!--GENERAL-->
<p class="results" id="results" aria-live="polite" hidden></p><div id="classes"><!--SECTIONS--></div><p class="no-results" id="no-results" hidden>No matching changes. Try another search.</p></div></div></main>
<footer><div><a class="brand footer-brand" href="#top"><span class="brand"><img class="header-logo" src="assets/tf2_shiny_icon_transparent.svg" alt=""></span><span>TF2 <b>BALANCE</b><small>COMMUNITY SERVER MOD</small></span></a><p>Images from the <a href="https://wiki.teamfortress.com/wiki/Weapons">Team Fortress Wiki</a>. Team Fortress 2 is a trademark of Valve Corporation. Not affiliated with Valve.</p></div><div class="footer-links"><a class="github-link" href="https://github.com/Lcbx/tf2_balance_mod"><svg aria-hidden="true"><use href="#icon-github"></use></svg>GitHub ↗</a><a href="https://wiki.teamfortress.com/wiki/Weapons">TF2 WIKI ↗</a><a href="#top">BACK TO TOP ↑</a></div></footer></body></html>'''


if __name__ == '__main__':
    build()
