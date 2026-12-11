/* Lara's site: the live orbs, the films, and things that appear as you scroll. */
(function () {
  'use strict';
  document.documentElement.classList.add('js');
  var reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  var $ = function (s, r) { return (r || document).querySelector(s); };
  var $$ = function (s, r) { return Array.prototype.slice.call((r || document).querySelectorAll(s)); };

  // The pill bar: the section you are in is marked.
  var bar = $('#bar');
  var links = $$('.bar nav a');
  var sections = links.map(function (a) { return $(a.getAttribute('href')); });
  var words = $$('#statement .w');
  function lightWords() {
    var st = $('#statement'); if (!st) return;
    var r = st.getBoundingClientRect(), vh = window.innerHeight;
    var p = (vh * 0.8 - r.top) / (r.height + vh * 0.35);
    var n = reduce ? words.length : Math.round(Math.min(Math.max(p, 0), 1) * words.length);
    words.forEach(function (w, i) { w.classList.toggle('lit', i < n); });
  }
  function onScroll() {
    if (bar) { bar.classList.toggle('scrolled', window.scrollY > 40); bar.classList.toggle('gone', window.scrollY > window.innerHeight * 1.6); }
    var y = window.scrollY + window.innerHeight * 0.35, here = -1;
    sections.forEach(function (s, i) { if (s && s.offsetTop <= y) here = i; });
    links.forEach(function (a, i) { a.classList.toggle('here', i === here); });
    lightWords();
  }
  window.addEventListener('scroll', onScroll, { passive: true });
  window.addEventListener('resize', onScroll);

  // Things appear as they come into view.
  $$('.movie .wrap > *, .movie-frame, .film .wrap > *, .how-right > *, .can .wrap > *, .looks .wrap > *, .reach-grid > div, .safe .wrap > *, .dl .wrap > *, .setup .wrap > *, .guide li, .tile, .look, .two > div').forEach(function (e) { e.classList.add('rv'); });
  var rv = $$('.rv');
  if ('IntersectionObserver' in window && !reduce) {
    var io = new IntersectionObserver(function (es) {
      es.forEach(function (e) { if (e.isIntersecting) { e.target.classList.add('in'); io.unobserve(e.target); } });
    }, { threshold: 0.08, rootMargin: '0px 0px -5% 0px' });
    rv.forEach(function (el) { io.observe(el); });
  } else { rv.forEach(function (el) { el.classList.add('in'); }); }

  // Eyes follow the mouse.
  var mouse = null, lastMove = 0;
  window.addEventListener('pointermove', function (e) { if (e.pointerType === 'mouse') { mouse = { x: e.clientX, y: e.clientY }; lastMove = performance.now(); } }, { passive: true });
  document.addEventListener('mouseleave', function () { mouse = null; });
  function pointerFor(canvas) {
    if (!mouse || performance.now() - lastMove > 6000) return null;
    var r = canvas.getBoundingClientRect();
    var dx = mouse.x - (r.left + r.width / 2), dy = mouse.y - (r.top + r.height / 2), d = Math.hypot(dx, dy);
    if (d < 0.5) return { dx: 0, dy: 0 };
    var s = Math.min(1, d / Math.max(r.width * 0.28, 60));
    return { dx: dx / d * s, dy: dy / d * s };
  }
  function make(el, opts, follow) {
    if (!el || !window.LaraOrb) return null;
    var orb = new window.LaraOrb(el, Object.assign({ calm: reduce }, opts || {}));
    if ('IntersectionObserver' in window) new IntersectionObserver(function (es) { es.forEach(function (e) { e.isIntersecting ? orb.start() : orb.stop(); }); }).observe(el); else orb.start();
    if (follow !== false) (function loop() { orb.pointer = pointerFor(el); requestAnimationFrame(loop); })();
    window.addEventListener('resize', function () { orb.resize(); });
    return orb;
  }
  function voice(orb, on) {
    if (!orb) return;
    clearInterval(orb._v);
    if (!on) { orb.level = 0; return; }
    orb._v = setInterval(function () { orb.level = 0.25 + Math.random() * 0.6; }, 120);
  }

  var heroOrb = make($('#heroOrb'));
  // The name and the orb drift a little against the mouse.
  (function () {
    var hero = $('#top'); if (!hero || reduce) return;
    window.addEventListener('pointermove', function (e) {
      if (e.pointerType !== 'mouse') return;
      hero.style.setProperty('--mx', ((e.clientX / innerWidth) * 2 - 1).toFixed(3));
      hero.style.setProperty('--my', ((e.clientY / innerHeight) * 2 - 1).toFixed(3));
    }, { passive: true });
  })();
  var filmOrb = make($('#filmOrb'), null, false);
  if (window.LaraFilm) window.LaraFilm.start(filmOrb, reduce);

  // "How it works": her orb does what the step in view says.
  var how = make($('#howOrb'));
  var steps = $$('.step'), howCap = $('#howCap'), cur = null;
  function show(step) {
    if (!how || step === cur) return;
    cur = step;
    steps.forEach(function (s) { s.classList.toggle('active', s === step); });
    how.setActivity(step.dataset.act);
    if (step.hasAttribute('data-wake')) how.wake();
    voice(how, step.dataset.act === 'speaking' || step.dataset.act === 'listening');
    if (howCap) howCap.textContent = step.dataset.cap;
  }
  // The four steps play themselves, one after another; click one to jump to it.
  var cycle = null, held = 0, howSec = $('#how');
  function next() { if (performance.now() < held) return; show(steps[(steps.indexOf(cur) + 1) % steps.length]); }
  function startCycle() { if (!cycle && !reduce) cycle = setInterval(next, 3800); }
  function stopCycle() { clearInterval(cycle); cycle = null; }
  if ('IntersectionObserver' in window && howSec) new IntersectionObserver(function (es) { es.forEach(function (e) { e.isIntersecting ? startCycle() : stopCycle(); }); }, { threshold: 0.4 }).observe(howSec);
  if (steps[0]) show(steps[0]);
  steps.forEach(function (st) { st.tabIndex = 0; st.addEventListener('click', function () { held = performance.now() + 9000; show(st); }); st.addEventListener('keydown', function (e) { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); held = performance.now() + 9000; show(st); } }); });

  // Looks: choose one, then say something to her.
  var lookEls = $$('.look'), lookOrbs = {};
  lookEls.forEach(function (el) { lookOrbs[el.dataset.look] = make($('canvas', el), { look: el.dataset.look }); });
  var chosen = 'calm', faceCap = $('#faceCap');
  lookEls.forEach(function (el) {
    el.tabIndex = 0; el.setAttribute('role', 'button');
    var pick = function () {
      chosen = el.dataset.look;
      lookEls.forEach(function (x) { x.classList.toggle('on', x === el); });
      var h = el.querySelector('h3');
      if (faceCap && h) faceCap.textContent = h.textContent + ' is listening. Say something to her.';
    };
    el.addEventListener('click', pick);
    el.addEventListener('keydown', function (e) { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); pick(); } });
  });
  $$('.chip[data-feel]').forEach(function (b) {
    b.addEventListener('click', function () {
      var orb = lookOrbs[chosen]; if (!orb) return;
      orb.feel(b.dataset.feel);
      var warm = b.dataset.feel === 'thanks' || b.dataset.feel === 'praise';
      if (faceCap) faceCap.textContent = 'You: "' + b.dataset.say + '"' + (warm ? (chosen === 'calm' ? '  She blushes.' : '  He only smiles.') : '');
    });
  });

  // Always within reach: click her and the glass buttons slide out; click again, or stay away 5 seconds, and they slide back.
  var reachOrb = make($('#reachOrb'));
  var btn = $('#orbbtn'), row = $('#glassrow'), demo = $('#dockDemo'), away = null;
  function setOut(on) {
    row.classList.toggle('out', on); btn.setAttribute('aria-expanded', String(on));
    $$('.oval, input', row).forEach(function (o) { o.tabIndex = on ? 0 : -1; });
    if (reachOrb) { if (on) reachOrb.wake(); else reachOrb.setActivity('idle'); }
  }
  if (btn && row && demo) {
    btn.addEventListener('click', function () { setOut(!row.classList.contains('out')); });
    demo.addEventListener('mouseleave', function () { clearTimeout(away); away = setTimeout(function () { setOut(false); }, 5000); });
    demo.addEventListener('mouseenter', function () { clearTimeout(away); });
    if ('IntersectionObserver' in window && !reduce) {
      var once = new IntersectionObserver(function (es) { es.forEach(function (e) { if (e.isIntersecting) { setTimeout(function () { setOut(true); }, 500); once.disconnect(); } }); }, { threshold: 0.6 });
      once.observe(demo);
    }
  }

  onScroll();
})();

/* The film: one tap plays it with sound. */
(function () {
  const v = document.getElementById('movieVideo'), b = document.getElementById('moviePlay');
  if (!v || !b) return;
  const frame = v.parentElement;
  v.controls = false;
  b.addEventListener('click', () => { v.muted = false; v.controls = true; v.play(); });
  v.addEventListener('play', () => frame.classList.add('playing'));
  v.addEventListener('pause', () => { if (!v.seeking) frame.classList.remove('playing'); });
  v.addEventListener('ended', () => frame.classList.remove('playing'));
})();

/* The pencil board: draws while it is on screen; the level buttons redraw it. */
(function () {
  const svg = document.getElementById('boardSvg'), cap = document.getElementById('boardCap');
  if (!svg || !window.LaraBoard) return;
  const board = new window.LaraBoard(svg, cap, 'caveman');
  const still = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  let start = performance.now(), shown = false;
  if (still) board.render(4 * board.part + .1);
  new IntersectionObserver((es) => { shown = es[0].isIntersecting; }, { threshold: .2 }).observe(svg);
  document.querySelectorAll('.lv button').forEach((btn) => btn.addEventListener('click', () => {
    document.querySelectorAll('.lv button').forEach((o) => { o.classList.toggle('on', o === btn); o.setAttribute('aria-checked', String(o === btn)); });
    board.build(btn.dataset.level); start = performance.now();
    if (still) board.render(4 * board.part + .1);
  }));
  const loop = (now) => { if (shown && !still) board.render((now - start) / 1000); requestAnimationFrame(loop); };
  requestAnimationFrame(loop);
})();
