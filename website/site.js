/* Lara's site: her live orbs, the pencil board, the film, and things that appear as you scroll. */
(function () {
  'use strict';
  document.documentElement.classList.add('js');
  var reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  // Reveal on scroll.
  var seen = new IntersectionObserver(function (entries) {
    entries.forEach(function (e) { if (e.isIntersecting) { e.target.classList.add('in'); seen.unobserve(e.target); } });
  }, { rootMargin: '0px 0px -8% 0px' });
  document.querySelectorAll('.reveal, .card').forEach(function (el) { seen.observe(el); });

  // The bar turns to glass once you scroll, and marks the section you are in.
  var nav = document.getElementById('nav');
  var links = Array.prototype.slice.call(document.querySelectorAll('.nav nav a'));
  function onScroll() {
    nav.classList.toggle('solid', window.scrollY > 24);
    var y = window.scrollY + window.innerHeight * .35, current = null;
    links.forEach(function (a) { var s = document.querySelector(a.getAttribute('href')); if (s && s.offsetTop <= y) current = a; });
    links.forEach(function (a) { a.classList.toggle('on', a === current); });
  }
  window.addEventListener('scroll', onScroll, { passive: true }); onScroll();

  // Her orbs. Eyes follow the mouse when it is near.
  var mouse = null;
  window.addEventListener('pointermove', function (e) { if (e.pointerType === 'mouse') mouse = { x: e.clientX, y: e.clientY }; }, { passive: true });
  function pointerFor(el) {
    if (!mouse) return null;
    var r = el.getBoundingClientRect(), cx = r.left + r.width / 2, cy = r.top + r.height / 2;
    var reach = Math.max(260, r.width * 1.6), dx = (mouse.x - cx) / reach, dy = (mouse.y - cy) / reach;
    if (Math.hypot(dx, dy) > 1.6) return null;
    return { dx: Math.max(-1, Math.min(1, dx)), dy: Math.max(-1, Math.min(1, dy)) };
  }
  function orb(id) {
    var el = document.getElementById(id);
    if (!el || !window.LaraOrb) return null;
    var o = new window.LaraOrb(el, { calm: reduce });
    o.start();
    (function loop() { o.pointer = pointerFor(el); requestAnimationFrame(loop); })();
    window.addEventListener('resize', function () { o.resize(); });
    return o;
  }
  var hero = orb('heroOrb');
  orb('getOrb');
  // Hovering the hero orb makes her listen, as if you had tapped Right Shift.
  var heroEl = document.getElementById('heroOrb'), talk = null;
  if (hero && heroEl) {
    heroEl.addEventListener('pointerenter', function () {
      hero.wake();
      talk = setInterval(function () { hero.level = .2 + Math.random() * .5; }, 120);
    });
    heroEl.addEventListener('pointerleave', function () { clearInterval(talk); hero.level = 0; hero.setActivity('idle'); });
  }

  // The pencil board plays while it is on screen.
  var svg = document.getElementById('boardSvg'), cap = document.getElementById('boardCaption');
  if (svg && window.LaraBoard) {
    var board = new window.LaraBoard(svg, cap, 'caveman'), t0 = null, visible = false;
    var title = document.getElementById('boardTitle');
    new IntersectionObserver(function (es) { visible = es[0].isIntersecting; if (visible) t0 = null; }, { threshold: .35 }).observe(svg);
    (function loop(ms) {
      if (visible || t0 === null) {
        if (t0 === null) t0 = ms || 0;
        board.render(reduce ? board.length - 2 : ((ms || 0) - t0) / 1000);
      }
      requestAnimationFrame(loop);
    })();
    document.querySelectorAll('.levels button').forEach(function (b) {
      b.addEventListener('click', function () {
        document.querySelectorAll('.levels button').forEach(function (x) { x.setAttribute('aria-checked', String(x === b)); });
        board.build(b.dataset.level);
        title.textContent = window.LaraBoard.LESSONS[b.dataset.level].title;
        t0 = null;
      });
    });
  }

  // The film: plays muted while on screen; a button turns the sound on.
  var video = document.getElementById('filmVideo'), sound = document.getElementById('sound');
  if (video) {
    new IntersectionObserver(function (es) {
      if (es[0].isIntersecting && !reduce) video.play().catch(function () {}); else video.pause();
    }, { threshold: .4 }).observe(video);
    sound.addEventListener('click', function () {
      video.muted = !video.muted;
      sound.setAttribute('aria-pressed', String(!video.muted));
      if (!video.muted) video.play().catch(function () {});
    });
  }
})();
