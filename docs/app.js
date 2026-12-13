const search = document.querySelector('#search');
const sections = [...document.querySelectorAll('.class-section')];
const result = document.querySelector('#results');
const noResults = document.querySelector('#no-results');
const general = document.querySelector('#general');

search.addEventListener('input', () => {
  const query = search.value.trim().toLowerCase();
  let matches = 0;
  let generalMatches = 0;
  for (const card of general.querySelectorAll('.general-card')) {
    const show = !query || 'general all classes'.includes(query) || card.textContent.toLowerCase().includes(query);
    card.hidden = !show;
    if (show) generalMatches++;
  }
  general.hidden = generalMatches === 0;
  matches += generalMatches;
  for (const section of sections) {
    let visible = 0;
    const classMatches = section.querySelector('h2').textContent.toLowerCase().includes(query);
    for (const item of section.querySelectorAll('.item')) {
      const show = !query || classMatches || item.dataset.search.includes(query);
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
