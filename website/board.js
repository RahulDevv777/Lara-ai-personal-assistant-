/* Lara's pencil board for the website: the same hand-drawn look as the app. A small lesson ("how the internet works")
   is drawn part by part while its words type underneath. Every frame is a function of time, so the board can play
   live or be recorded frame by frame. */
(function () {
  'use strict';

  const NS = 'http://www.w3.org/2000/svg';
  const clamp = (x, a, b) => Math.min(Math.max(x, a), b);
  const ease = (x) => { const t = clamp(x, 0, 1); return 1 - Math.pow(1 - t, 3); };

  /* The lesson at each level: what each box is called, what each arrow says, and what she says for each part. */
  const LESSONS = {
    caveman: {
      title: 'How the internet works',
      labels: ['You', 'Your box', 'Far box', 'The page'],
      arrows: ['tap', 'send note', 'send back'],
      says: ['You tap a name on your box.', 'Your box sends a little note down the wires.', 'A far box reads it and sends the page back.', 'Your box shows it to you. Done.']
    },
    intermediate: {
      title: 'How the internet works',
      labels: ['You', 'Browser', 'Server', 'Web page'],
      arrows: ['type', 'request', 'response'],
      says: ['You type an address into the browser.', 'The browser sends a request over the network.', 'A server finds the page and replies.', 'The browser draws the page for you.']
    },
    pro: {
      title: 'Loading a web page',
      labels: ['Client', 'DNS + TLS', 'Origin', 'Render'],
      arrows: ['URL', 'HTTPS GET', '200 OK'],
      says: ['The client parses the URL.', 'It resolves DNS and opens a TLS session.', 'The origin answers with HTML, CSS and JS.', 'The browser builds the DOM and paints it.']
    }
  };

  /* A seeded random, so the same board is drawn the same way every time. */
  function seeded(n) { return function () { n = (n * 16807) % 2147483647; return (n - 1) / 2147483646; }; }

  /* A pencil line from a to b: a gentle bow and a little overshoot at both ends, never wobbly. */
  function line(rnd, ax, ay, bx, by, over) {
    over = over === undefined ? 3 : over;
    const dx = bx - ax, dy = by - ay, len = Math.hypot(dx, dy) || 1, ux = dx / len, uy = dy / len;
    const sx = ax - ux * over * rnd(), sy = ay - uy * over * rnd();
    const ex = bx + ux * over * rnd(), ey = by + uy * over * rnd();
    const bow = (rnd() - .5) * len * .03;
    const cx = (sx + ex) / 2 - uy * bow, cy = (sy + ey) / 2 + ux * bow;
    return `M${sx.toFixed(1)} ${sy.toFixed(1)} Q${cx.toFixed(1)} ${cy.toFixed(1)} ${ex.toFixed(1)} ${ey.toFixed(1)}`;
  }
  function box(rnd, x, y, w, h) {
    return [line(rnd, x, y, x + w, y, 5), line(rnd, x + w, y, x + w, y + h, 5), line(rnd, x + w, y + h, x, y + h, 5), line(rnd, x, y + h, x, y, 5)];
  }
  function ring(rnd, cx, cy, r) {
    let d = '';
    const n = 28, start = rnd() * Math.PI * 2, wob = r * .05;
    for (let i = 0; i <= n + 2; i++) {
      const a = start + i / n * Math.PI * 2, rr = r + Math.sin(i * 1.7 + start) * wob * .5 + (i > n ? r * .04 : 0);
      d += (i ? 'L' : 'M') + (cx + Math.cos(a) * rr).toFixed(1) + ' ' + (cy + Math.sin(a) * rr).toFixed(1);
    }
    return d;
  }

  /* The little drawings, in a 70 x 60 box at (x, y). */
  const PROPS = [
    function person(rnd, x, y) {
      const cx = x + 35;
      return [ring(rnd, cx, y + 10, 8), line(rnd, cx, y + 19, cx, y + 40, 1), line(rnd, cx - 14, y + 27, cx + 14, y + 27, 1),
        line(rnd, cx, y + 40, cx - 11, y + 58, 1), line(rnd, cx, y + 40, cx + 11, y + 58, 1)];
    },
    function laptop(rnd, x, y) {
      return box(rnd, x + 10, y + 6, 50, 34).concat([line(rnd, x + 2, y + 50, x + 68, y + 50, 2), line(rnd, x + 10, y + 40, x + 2, y + 50, 1), line(rnd, x + 60, y + 40, x + 68, y + 50, 1)]);
    },
    function server(rnd, x, y) {
      const out = [];
      for (let i = 0; i < 3; i++) out.push.apply(out, box(rnd, x + 14, y + 2 + i * 19, 42, 15));
      for (let i = 0; i < 3; i++) out.push(ring(rnd, x + 22, y + 9.5 + i * 19, 2));
      return out;
    },
    function page(rnd, x, y) {
      return [line(rnd, x + 16, y + 2, x + 46, y + 2, 2), line(rnd, x + 46, y + 2, x + 56, y + 12, 1), line(rnd, x + 56, y + 12, x + 56, y + 58, 2),
        line(rnd, x + 56, y + 58, x + 16, y + 58, 2), line(rnd, x + 16, y + 58, x + 16, y + 2, 2),
        line(rnd, x + 23, y + 22, x + 49, y + 22, 1), line(rnd, x + 23, y + 32, x + 49, y + 32, 1), line(rnd, x + 23, y + 42, x + 40, y + 42, 1)];
    }
  ];

  const W = 720, H = 260, XS = [70, 250, 430, 610], PY = 70;

  class Board {
    /* svg: an <svg> element to draw in; caption: an element for her words; level: caveman, intermediate or pro. */
    constructor(svg, caption, level) {
      this.svg = svg; this.caption = caption;
      this.part = 2.6;          // seconds per part
      this.hold = 2.4;          // seconds the finished drawing stays before it starts again
      this.build(level || 'caveman');
    }

    get length() { return 4 * this.part + this.hold; }

    build(level) {
      this.level = LESSONS[level] ? level : 'caveman';
      const L = LESSONS[this.level], svg = this.svg, rnd = seeded(7);
      while (svg.firstChild) svg.removeChild(svg.firstChild);
      svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
      this.strokes = []; this.texts = [];
      const add = (d, part, from, to, weight) => {
        for (const pass of [0, 1]) {
          const p = document.createElementNS(NS, 'path');
          p.setAttribute('d', d); p.setAttribute('pathLength', '1');
          p.setAttribute('class', pass ? 'pencil ghost' : 'pencil');
          if (weight) p.style.strokeWidth = weight;
          if (pass) p.setAttribute('transform', 'translate(.6 .5)');
          svg.appendChild(p);
          this.strokes.push({ el: p, part, from, to });
        }
      };
      const text = (str, x, y, part, cls) => {
        const t = document.createElementNS(NS, 'text');
        t.textContent = str; t.setAttribute('x', x); t.setAttribute('y', y); t.setAttribute('class', cls);
        svg.appendChild(t);
        this.texts.push({ el: t, part });
      };
      for (let i = 0; i < 4; i++) {
        const strokes = PROPS[i](rnd, XS[i] - 35, PY);
        strokes.forEach((d, k) => add(d, i, k / strokes.length * .55, (k + 1) / strokes.length * .55 + .1));
        text(L.labels[i], XS[i], PY + 92, i, 'label');
        if (i > 0) {
          const ax = XS[i - 1] + 48, bx = XS[i] - 48, y = PY + 30;
          add(line(rnd, ax, y, bx, y, 2), i, .05, .35, 1.6);
          add(line(rnd, bx - 9, y - 6, bx, y, 0) + ' ' + line(rnd, bx, y, bx - 9, y + 6, 0), i, .3, .42, 1.6);
          text(L.arrows[i - 1], (ax + bx) / 2, y - 12, i, 'note');
        }
      }
      this.says = L.says;
    }

    /* Draws the board as it is `t` seconds into the lesson (it loops). */
    render(t) {
      const T = ((t % this.length) + this.length) % this.length;
      const fade = T > this.length - .5 ? 1 - (T - (this.length - .5)) / .5 : 1;
      const now = Math.min(3, Math.floor(T / this.part));
      for (const s of this.strokes) {
        const local = (T - s.part * this.part) / this.part;
        const k = ease((local - s.from) / Math.max(.01, s.to - s.from));
        s.el.style.strokeDashoffset = String(1 - k);
        s.el.style.opacity = String((s.part === now ? 1 : .75) * fade * (k > 0 ? 1 : 0));
      }
      for (const x of this.texts) {
        const local = (T - x.part * this.part) / this.part;
        const k = ease((local - .35) / .3);
        x.el.style.opacity = String(k * (x.part === now ? 1 : .85) * fade);
      }
      if (this.caption) {
        const words = this.says[now].split(' ');
        const shown = clamp(Math.ceil((T - now * this.part) / (this.part * .55) * words.length), 0, words.length);
        const text = words.slice(0, shown).join(' ');
        if (this.caption.textContent !== text) this.caption.textContent = text;
        this.caption.style.opacity = String(fade);
      }
    }
  }

  Board.LESSONS = LESSONS;
  window.LaraBoard = Board;
})();
