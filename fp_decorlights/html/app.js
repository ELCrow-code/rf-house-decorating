// FiveM Project: fp_decorlights colour picker. Steady colours only.
(function () {
  'use strict';
  const RES = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'fp_decorlights';
  const $ = (id) => document.getElementById(id);
  const app = $('app'), svc = $('svc'), ctx = svc.getContext('2d'), dot = $('svdot'), hue = $('hue'), hex = $('hex'), swatch = $('swatch');
  let h = 30, s = 0.45, v = 1, brightness = 2, range = 2, presets = [], timer = null;

  function post(name, data) {
    return fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(data || {}) }).catch(() => {});
  }
  function hsvToRgb(hh, ss, vv) {
    const c = vv * ss, x = c * (1 - Math.abs(((hh / 60) % 2) - 1)), m = vv - c;
    let r = 0, g = 0, b = 0;
    if (hh < 60) { r = c; g = x; } else if (hh < 120) { r = x; g = c; } else if (hh < 180) { g = c; b = x; }
    else if (hh < 240) { g = x; b = c; } else if (hh < 300) { r = x; b = c; } else { r = c; b = x; }
    return [Math.round((r + m) * 255), Math.round((g + m) * 255), Math.round((b + m) * 255)];
  }
  function rgbToHsv(r, g, b) {
    r /= 255; g /= 255; b /= 255;
    const max = Math.max(r, g, b), min = Math.min(r, g, b), d = max - min;
    let hh = 0;
    if (d) {
      if (max === r) hh = 60 * (((g - b) / d) % 6); else if (max === g) hh = 60 * ((b - r) / d + 2); else hh = 60 * ((r - g) / d + 4);
    }
    if (hh < 0) hh += 360;
    return [hh, max ? d / max : 0, max];
  }
  const toHex = (rgb) => '#' + rgb.map((n) => n.toString(16).padStart(2, '0')).join('').toUpperCase();

  function drawSV() {
    const w = svc.width, ht = svc.height;
    ctx.fillStyle = `hsl(${h},100%,50%)`; ctx.fillRect(0, 0, w, ht);
    const white = ctx.createLinearGradient(0, 0, w, 0); white.addColorStop(0, '#fff'); white.addColorStop(1, 'rgba(255,255,255,0)');
    ctx.fillStyle = white; ctx.fillRect(0, 0, w, ht);
    const black = ctx.createLinearGradient(0, 0, 0, ht); black.addColorStop(0, 'rgba(0,0,0,0)'); black.addColorStop(1, '#000');
    ctx.fillStyle = black; ctx.fillRect(0, 0, w, ht);
  }
  function rgb() { return hsvToRgb(h, s, v); }
  function update(sendNow) {
    const c = rgb();
    drawSV();
    dot.style.left = (s * svc.width) + 'px';
    dot.style.top = ((1 - v) * svc.height) + 'px';
    hue.value = Math.round(h);
    swatch.style.background = toHex(c);
    if (document.activeElement !== hex) hex.value = toHex(c);
    document.querySelectorAll('#bright button').forEach((b) => b.classList.toggle('on', +b.dataset.v === brightness));
    document.querySelectorAll('#range button').forEach((b) => b.classList.toggle('on', +b.dataset.v === range));
    document.querySelectorAll('#presets button').forEach((b) => b.classList.toggle('on', b.dataset.hex === toHex(c)));
    clearTimeout(timer);
    timer = setTimeout(() => post('preview', payload()), sendNow ? 0 : 80);
  }
  function payload() { const c = rgb(); return { r: c[0], g: c[1], b: c[2], brightness, range }; }
  function setRgb(r, g, b) { [h, s, v] = rgbToHsv(r, g, b); update(true); }

  function buildPresets() {
    const wrap = $('presets'); wrap.innerHTML = '';
    presets.forEach((p) => {
      const b = document.createElement('button');
      const hx = toHex([p.r, p.g, p.b]);
      b.style.background = hx; b.title = p.label; b.dataset.hex = hx;
      b.onclick = () => setRgb(p.r, p.g, p.b);
      wrap.appendChild(b);
    });
  }

  let dragging = false;
  function pickSV(e) {
    const rect = svc.getBoundingClientRect();
    s = Math.min(1, Math.max(0, (e.clientX - rect.left) / rect.width));
    v = Math.min(1, Math.max(0.05, 1 - (e.clientY - rect.top) / rect.height));
    update(false);
  }
  $('sv').addEventListener('mousedown', (e) => { dragging = true; pickSV(e); });
  window.addEventListener('mousemove', (e) => { if (dragging) pickSV(e); });
  window.addEventListener('mouseup', () => { dragging = false; });
  hue.addEventListener('input', () => { h = +hue.value % 360; update(false); });
  hex.addEventListener('change', () => {
    const m = /^#?([0-9a-f]{6})$/i.exec(hex.value.trim());
    if (m) { const n = parseInt(m[1], 16); setRgb((n >> 16) & 255, (n >> 8) & 255, n & 255); } else update(true);
  });
  document.querySelectorAll('#bright button').forEach((b) => b.onclick = () => { brightness = +b.dataset.v; update(true); });
  document.querySelectorAll('#range button').forEach((b) => b.onclick = () => { range = +b.dataset.v; update(true); });
  $('save').onclick = () => post('save', payload());
  $('off').onclick = () => post('off', {});
  $('cancel').onclick = () => post('close', {});
  $('x').onclick = () => post('close', {});
  document.addEventListener('keydown', (e) => {
    if (app.classList.contains('hidden')) return;
    if (e.key === 'Escape') { e.preventDefault(); post('close', {}); }
  });

  window.addEventListener('message', (e) => {
    const d = e.data || {};
    if (d.action === 'open') {
      presets = Array.isArray(d.presets) ? d.presets : [];
      buildPresets();
      const c = d.current;
      brightness = (c && c.brightness) || 2;
      range = (c && c.range) || 2;
      $('off').disabled = !d.hasColour;
      $('off').style.opacity = d.hasColour ? 1 : 0.4;
      app.classList.remove('hidden');
      if (c) setRgb(c.r, c.g, c.b); else setRgb(255, 196, 140);
    } else if (d.action === 'close') {
      app.classList.add('hidden');
    }
  });
})();
