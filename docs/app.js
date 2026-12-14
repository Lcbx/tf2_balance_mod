const search = document.querySelector('#search');
const sections = [...document.querySelectorAll('.class-section')];
const result = document.querySelector('#results');
const noResults = document.querySelector('#no-results');
const general = document.querySelector('#general');
const classNames = new Set(sections.map(section => section.querySelector('h2').textContent.toLowerCase()));
const weaponSlots = new Set(['primary', 'secondary', 'melee']);

search.addEventListener('input', () => {
  const query = search.value.trim().toLowerCase();
  const terms = query ? query.split(/\s+/) : [];
  const classes = terms.filter(term => classNames.has(term));
  const slots = terms.filter(term => weaponSlots.has(term));
  const keywords = terms.filter(term => !classNames.has(term) && !weaponSlots.has(term));
  let matches = 0;
  let generalMatches = 0;
  for (const card of general.querySelectorAll('.general-card')) {
    const show = !classes.length && !slots.length && keywords.every(term =>
      'general all classes'.includes(term) || card.dataset.search.includes(term));
    card.hidden = !show;
    if (show) generalMatches++;
  }
  general.hidden = generalMatches === 0;
  matches += generalMatches;
  for (const section of sections) {
    let visible = 0;
    const className = section.querySelector('h2').textContent.toLowerCase();
    for (const item of section.querySelectorAll('.item')) {
      const slot = item.querySelector('.item-meta').textContent.toLowerCase();
      const show = classes.every(term => className === term)
        && slots.every(term => slot === term)
        && keywords.every(term => className.includes(term) || item.dataset.search.includes(term));
      item.hidden = !show;
      if (show) visible++;
    }
    section.hidden = visible === 0;
    matches += visible;
  }
  result.hidden = !query;
  result.textContent = `${matches} matching ${matches === 1 ? 'entry' : 'entries'}`;
  noResults.hidden = !query || matches !== 0;
});

document.querySelector('.class-nav').addEventListener('click', (event) => {
  if (event.target.closest('a') && search.value) {
    search.value = '';
    search.dispatchEvent(new Event('input'));
  }
});

document.addEventListener('keydown', (event) => {
  if (event.key === '/' && !event.ctrlKey && !event.metaKey && !event.altKey && !/^(INPUT|TEXTAREA)$/.test(document.activeElement.tagName)) {
    event.preventDefault();
    search.focus();
  }
});
