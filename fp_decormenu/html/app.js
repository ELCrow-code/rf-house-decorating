// FiveM Project: fp_decormenu picture grid
(function () {
  'use strict';
  const RES = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'fp_decormenu';
  const $ = (id) => document.getElementById(id);
  const app = $('app'), grid = $('grid'), cats = $('cats'), search = $('search'), crumb = $('crumb'), empty = $('empty');
  const MAX_RECENT = 24;
  let categories = [], favorites = [], recent = [], current = 'All', byObject = {};

  function post(name, data) {
    return fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(data || {}) }).catch(() => {});
  }

  function allItems() {
    const out = [];
    categories.forEach((c) => (c.items || []).forEach((i) => out.push(i)));
    return out;
  }

  function itemsFor(name) {
    if (name === 'All') return allItems();
    if (name === 'Favorites') return favorites.map((o) => byObject[o]).filter(Boolean);
    if (name === 'Recent') return recent.map((o) => byObject[o]).filter(Boolean);
    const c = categories.find((x) => x.name === name);
    return c ? (c.items || []) : [];
  }

  function navRow(name, count) {
    const d = document.createElement('div');
    d.className = 'cat' + (current === name ? ' active' : '');
    d.innerHTML = '<span></span><span class="n"></span>';
    d.firstChild.textContent = name;
    d.lastChild.textContent = count;
    d.onclick = () => { current = name; search.value = ''; render(); };
    return d;
  }

  function renderNav() {
    cats.innerHTML = '';
    cats.appendChild(navRow('All', allItems().length));
    cats.appendChild(navRow('Favorites', itemsFor('Favorites').length));
    cats.appendChild(navRow('Recent', itemsFor('Recent').length));
    const sep = document.createElement('div'); sep.className = 'sep'; cats.appendChild(sep);
    categories.forEach((c) => cats.appendChild(navRow(c.name, (c.items || []).length)));
  }

  function placeholder(thumb, label) {
    thumb.innerHTML = '';
    const ph = document.createElement('div');
    ph.className = 'ph';
    ph.textContent = (label || '?').trim().charAt(0).toUpperCase();
    thumb.appendChild(ph);
  }

  function card(item) {
    const el = document.createElement('div');
    el.className = 'card';
    const thumb = document.createElement('div');
    thumb.className = 'thumb';
    const srcs = [item.thumb, item.fallback].filter(Boolean);
    if (srcs.length) {
      const img = document.createElement('img');
      img.loading = 'lazy';
      img.alt = '';
      let n = 0;
      img.onerror = () => { n++; if (n < srcs.length) img.src = srcs[n]; else placeholder(thumb, item.label); };
      img.src = srcs[0];
      thumb.appendChild(img);
    } else {
      placeholder(thumb, item.label);
    }
    const meta = document.createElement('div');
    meta.className = 'meta';
    const label = document.createElement('div');
    label.className = 'label';
    label.textContent = item.label || item.object;
    label.title = item.description ? `${item.label} - ${item.description}` : (item.label || item.object);
    const sub = document.createElement('div');
    sub.className = 'sub';
    const price = document.createElement('span');
    price.className = 'price';
    if (typeof item.price === 'number') price.textContent = '$' + item.price.toLocaleString('en-US');
    sub.appendChild(price);
    if (item.light) { const b = document.createElement('span'); b.className = 'badge'; b.textContent = 'Colour'; sub.appendChild(b); }
    meta.appendChild(label); meta.appendChild(sub);
    const star = document.createElement('div');
    star.className = 'star' + (favorites.includes(item.object) ? ' on' : '');
    star.textContent = '\u2605';
    star.title = 'Favorite';
    star.onclick = (e) => {
      e.stopPropagation();
      const i = favorites.indexOf(item.object);
      if (i >= 0) favorites.splice(i, 1); else favorites.unshift(item.object);
      post('saveFavorites', { favorites });
      render();
    };
    el.appendChild(star); el.appendChild(thumb); el.appendChild(meta);
    el.onclick = () => choose(item);
    return el;
  }

  function choose(item) {
    recent = [item.object].concat(recent.filter((o) => o !== item.object)).slice(0, MAX_RECENT);
    post('select', { object: item.object, label: item.label, recent });
  }

  function render() {
    renderNav();
    const q = search.value.trim().toLowerCase();
    let list;
    if (q) {
      list = allItems().filter((i) => (i.label || '').toLowerCase().includes(q) || (i.object || '').toLowerCase().includes(q));
      crumb.textContent = `Search: ${search.value.trim()} (${list.length})`;
    } else {
      list = itemsFor(current);
      crumb.textContent = `${current} (${list.length})`;
    }
    grid.innerHTML = '';
    const frag = document.createDocumentFragment();
    list.forEach((i) => frag.appendChild(card(i)));
    grid.appendChild(frag);
    empty.classList.toggle('hidden', list.length > 0);
    grid.scrollTop = 0;
  }

  function open(data) {
    categories = Array.isArray(data.categories) ? data.categories : [];
    favorites = Array.isArray(data.favorites) ? data.favorites : [];
    recent = Array.isArray(data.recent) ? data.recent : [];
    byObject = {};
    allItems().forEach((i) => { if (!byObject[i.object]) byObject[i.object] = i; });
    if (current !== 'All' && current !== 'Favorites' && current !== 'Recent' && !categories.find((c) => c.name === current)) current = 'All';
    search.value = '';
    app.classList.remove('hidden');
    render();
    setTimeout(() => search.focus(), 50);
  }

  window.addEventListener('message', (e) => {
    const d = e.data || {};
    if (d.action === 'open') open(d);
    else if (d.action === 'close') app.classList.add('hidden');
  });

  search.addEventListener('input', render);
  $('close').onclick = () => post('close', {});
  $('classic').onclick = () => post('close', { classic: true });
  document.addEventListener('keydown', (e) => {
    if (app.classList.contains('hidden')) return;
    if (e.key === 'Escape' || (e.key === 'Backspace' && document.activeElement !== search)) { e.preventDefault(); post('close', {}); }
  });
})();
