/* Lara's orb, drawn on a canvas. The same face as the app: eyes that follow the pointer, blinks, winks, and faces
   that answer what is said. Everything eases with springs, so nothing jumps. */
(function () {
  'use strict';

  const LOOKS = {
    calm:      { glow: [.74, .70, .94], second: [.50, .38, .88], deep: [.05, .04, .10], wash1: [.36, .30, .80], wash2: [.66, .22, .58], third: [.30, .78, .78], spark: [.55, .70, 1.0] },
    commander: { glow: [.96, .64, .56], second: [.92, .40, .30], deep: [.09, .04, .05], wash1: [.74, .26, .24], wash2: [.90, .48, .20], third: [.98, .78, .36], spark: [1.0, .75, .5] },
    butler:    { glow: [.96, .86, .62], second: [.93, .74, .36], deep: [.08, .06, .03], wash1: [.72, .56, .20], wash2: [.58, .26, .20], third: [.95, .80, .45], spark: [1.0, .88, .55] }
  };

  const clamp = (x, a, b) => Math.min(Math.max(x, a), b);
  const smooth = (x) => { const t = clamp(x, 0, 1); return t * t * (3 - 2 * t); };
  const rgba = (c, a) => `rgba(${Math.round(c[0] * 255)},${Math.round(c[1] * 255)},${Math.round(c[2] * 255)},${clamp(a, 0, 1)})`;
  const mix = (a, b, k) => [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k];
  const rand = (a, b) => a + Math.random() * (b - a);

  /* A damped spring: glides to its target and may overshoot a hair, like something alive. */
  class Spring {
    constructor(x) { this.x = x; this.v = 0; }
    step(target, w, zeta, dt) {
      const n = Math.max(1, Math.ceil(dt / 0.008)), h = dt / n;
      for (let i = 0; i < n; i++) {
        this.v += (w * w * (target - this.x) - 2 * zeta * w * this.v) * h;
        this.x += this.v * h;
      }
    }
  }

  /* What a few seconds of each feeling does to the face. */
  const MOODS = { thanks: 4, praise: 4, greeting: 2.6, scold: 3.5, hurry: 1, goodbye: 3.2 };

  class Orb {
    constructor(canvas, opts) {
      opts = opts || {};
      this.canvas = canvas;
      this.ctx = canvas.getContext('2d');
      this.look = opts.look || 'calm';
      this.activity = 'idle';
      this.level = 0;
      this.pointer = null;           // {dx, dy} in pixels from the orb's centre, or null
      this.calm = !!opts.calm;       // reduce motion
      this.mood = null; this.moodUntil = 0; this.alertUntil = 0;
      this.sp = {
        gx: new Spring(0), gy: new Spring(0), open: new Spring(1), height: new Spring(1), smile: new Spring(0), tilt: new Spring(0),
        aura: new Spring(.3), body: new Spring(1), shake: new Spring(0), anger: new Spring(0), lift: new Spring(0), blush: new Spring(0), alert: new Spring(0), dots: new Spring(0), speak: new Spring(0)
      };
      this.levelS = 0; this.last = null;
      this.nextBlink = null; this.blinkStart = null; this.nextWink = null; this.winkStart = null; this.winkRight = false;
      this.nextGlance = null; this.glance = [0, 0]; this.glanceUntil = 0;
      this.happyUntil = 0; this.prev = 'idle';
      this.resize();
      this.running = false;
      this.tick = this.tick.bind(this);
    }

    resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      const rect = this.canvas.getBoundingClientRect();
      const size = Math.max(60, Math.round(rect.width || this.canvas.width));
      this.size = size;
      this.canvas.width = Math.round(size * dpr);
      this.canvas.height = Math.round(size * dpr);
      this.dpr = dpr;
    }

    start() { if (!this.running) { this.running = true; requestAnimationFrame(this.tick); } }
    stop() { this.running = false; }

    setLook(look) { if (LOOKS[look]) this.look = look; }
    setActivity(a) { this.activity = a; }
    feel(name) {
      if (!MOODS[name]) return;
      this.mood = name; this.moodUntil = performance.now() / 1000 + MOODS[name];
      if (name === 'hurry') this.alertUntil = performance.now() / 1000 + 0.9;
    }
    wake() { this.alertUntil = performance.now() / 1000 + 0.9; this.activity = 'listening'; }

    tick(ms) {
      if (!this.running) return;
      const now = ms / 1000;
      const dt = clamp(now - (this.last === null ? now - 1 / 60 : this.last), 0, 0.1);
      this.last = now;
      const pose = this.step(now, dt);
      this.draw(pose, now);
      requestAnimationFrame(this.tick);
    }

    step(now, dt) {
      const s = this.sp, calm = this.calm, act = this.activity;
      if (this.nextBlink === null) { this.nextBlink = now + rand(2, 5); this.nextWink = now + rand(10, 20); this.nextGlance = now + rand(1.5, 4); }
      // Blinks: the lid closes fast and opens a little slower, sometimes twice.
      if (this.blinkStart === null && now >= this.nextBlink) this.blinkStart = now;
      let blink = 0;
      if (this.blinkStart !== null) {
        const p = (now - this.blinkStart) / 0.21;
        if (p >= 1) { this.blinkStart = null; this.nextBlink = now + (Math.random() < .15 ? .15 : rand(2.5, 6)); }
        else blink = p < .36 ? smooth(p / .36) : 1 - smooth((p - .36) / .64);
      }
      // A wink with one eye, only while idle.
      let wink = 0;
      if (this.winkStart === null && now >= this.nextWink) {
        if (act === 'idle' && !calm) { this.winkStart = now; this.winkRight = Math.random() < .5; } else this.nextWink = now + rand(10, 20);
      }
      if (this.winkStart !== null) {
        const p = (now - this.winkStart) / 0.7;
        if (p >= 1) { this.winkStart = null; this.nextWink = now + rand(12, 25); }
        else wink = p < .22 ? smooth(p / .22) : p < .55 ? 1 : 1 - smooth((p - .55) / .45);
      }
      // Looking about on her own when the pointer is not near.
      if (now >= this.nextGlance) {
        if (!calm && (act === 'idle' || act === 'listening')) { this.glance = [rand(-.9, .9), rand(-.6, .55)]; this.glanceUntil = now + rand(.9, 2.2); }
        this.nextGlance = now + rand(2, 5.5);
      }
      if (now > this.glanceUntil) this.glance = [0, 0];
      if (this.prev === 'thinking' && act === 'speaking') this.happyUntil = now + .8;
      this.prev = act;

      const t = performance.now() / 1000;
      const felt = t < this.moodUntil ? this.mood : null;
      const alerting = t < this.alertUntil;
      const thanked = felt === 'thanks' || felt === 'praise';

      const raw = clamp(this.level, 0, 1);
      this.levelS += (raw - this.levelS) * (1 - Math.exp(-(raw > this.levelS ? 12 : 4) * dt));
      const lvl = this.levelS;

      let gaze = this.pointer ? [this.pointer.dx, this.pointer.dy] : this.glance;
      let o = 1, h = 1, sm = 0, tl = 0, au = .3, bd = 1 + .02 * Math.sin(now * 1.3), an = 0, lf = 0;
      switch (act) {
        case 'listening': o = 1.12; au = .35 + Math.min(lvl * 4, .6); bd = 1 + Math.min(lvl * 3, .08); break;
        case 'thinking':
          o = .82; lf = .3; au = .6 + .1 * Math.sin(now * 1.8);
          if (!this.pointer) gaze = [Math.sin(now * .9) * .6, -.45 + .1 * Math.sin(now * 1.7)];
          break;
        case 'speaking': {
          const m = (.5 + .5 * Math.sin(now * 3.1)) * (.65 + .35 * Math.sin(now * 5.3 + 1));
          h = 1 + .07 * m + .12 * lvl; au = .5 + .12 * m; bd = 1 + .012 * m;
          if (!this.pointer) gaze = [Math.sin(now * .6) * .25, .05 * Math.sin(now * 1.1)];
          break;
        }
        case 'error': o = .18; tl = -.4; an = 1; au = .7; break;
        default: break;
      }
      if (now < this.happyUntil || thanked || felt === 'greeting' || felt === 'goodbye') sm = 1;
      if (felt === 'goodbye') o = Math.min(o, .7);
      if (felt === 'scold' && act !== 'error') { tl = .3; o = .6; au = .15; }
      if (alerting && act !== 'error') { o = 1.35; lf = 1; tl = 0; }
      sm = Math.min(1, sm + .45 * wink);
      if (sm > .3) h = 1;

      s.gx.step(gaze[0], 10, .8, dt); s.gy.step(gaze[1], 10, .8, dt);
      s.open.step(o, 16, 1, dt); s.height.step(h, 12, 1, dt);
      s.smile.step(sm, 9, 1, dt); s.tilt.step(tl, 8, 1, dt);
      s.aura.step(au, 4, 1, dt); s.body.step(bd, 9, 1, dt);
      const shaking = (act === 'error' || (alerting && this.alertUntil - t > .35)) && !calm;
      s.shake.step(shaking ? 1 : 0, 12, 1, dt);
      s.anger.step(an, 10, 1, dt); s.lift.step(lf, 12, .9, dt);
      s.blush.step(thanked ? 1 : 0, 5, 1, dt); s.alert.step(alerting ? 1 : 0, 14, 1, dt);
      const busy = act === 'speaking' || act === 'thinking';
      s.dots.step(busy ? 1 : 0, 7, 1, dt); s.speak.step(act === 'speaking' ? 1 : 0, 8, 1, dt);

      const open = s.open.x * (1 - blink);
      return {
        gx: clamp(s.gx.x, -1.05, 1.05), gy: clamp(s.gy.x, -1.05, 1.05),
        openL: Math.max(0, open * (this.winkRight ? 1 : 1 - wink)), openR: Math.max(0, open * (this.winkRight ? 1 - wink : 1)),
        height: s.height.x, smile: clamp(s.smile.x, 0, 1), tilt: s.tilt.x, aura: clamp(s.aura.x, 0, 1), body: s.body.x,
        anger: clamp(s.anger.x, 0, 1), lift: clamp(s.lift.x, 0, 1), blush: clamp(s.blush.x, 0, 1), alert: clamp(s.alert.x, 0, 1),
        dots: clamp(s.dots.x, 0, 1), speak: clamp(s.speak.x, 0, 1), energy: clamp(lvl, 0, 1),
        shakeX: Math.sin(now * 38) * .018 * s.shake.x, shakeY: Math.sin(now * 31 + 1) * .012 * s.shake.x
      };
    }

    /* A glow that fades smoothly to nothing at the far edge, so it never ends in a visible line. */
    fade(g, col, strength, curve) {
      curve = curve || 1.9;
      for (let i = 0; i <= 12; i++) { const u = i / 12; g.addColorStop(u, rgba(col, strength * Math.pow(1 - u, curve))); }
      return g;
    }

    draw(p, t) {
      const ctx = this.ctx, st = LOOKS[this.look], S = this.size;
      ctx.setTransform(this.dpr, 0, 0, this.dpr, 0, 0);
      ctx.clearRect(0, 0, S, S);
      const half = S / 2, R = half * .58, calm = this.calm;
      const mid = { x: half, y: half };
      const fx = (calm ? 0 : Math.sin(t * .45) * .05) + p.gx * .09;
      const fy = (calm ? 0 : Math.sin(t * .7 + 1) * .07) + p.gy * .06;
      const c = { x: mid.x + (fx + p.shakeX) * R, y: mid.y - R * .1 + (fy + p.shakeY) * R };
      const r = R * p.body;
      const glow = this.activity === 'error' ? [.92, .45, .50] : st.glow;
      const circle = (x, y, rad) => { ctx.beginPath(); ctx.arc(x, y, rad, 0, Math.PI * 2); };
      const radial = (x, y, r0, r1, col, strength, curve) => {
        const g = ctx.createRadialGradient(x, y, r0, x, y, r1);
        this.fade(g, col, strength, curve);
        ctx.fillStyle = g; circle(x, y, r1); ctx.fill();
      };

      // Aura: soft wisps of coloured gas that slowly swirl round her and melt into one another, adding light together.
      const a = t * .22, k = .45 + .5 * p.aura;
      const gas = [st.wash2, st.third, st.wash1, st.second, st.wash2, st.third, st.wash1];
      ctx.save(); ctx.globalCompositeOperation = 'lighter';
      const wisp = (col, strength, base, speed, orbit, size) => {
        const ang = base + (calm ? 0 : a * speed);
        const ox = Math.cos(ang) * orbit * R, oy = Math.sin(ang) * orbit * R * .9;
        const reach = Math.min(half * size, half - Math.max(Math.abs(ox), Math.abs(oy)) - 1);
        if (reach <= R * .9) return;
        radial(mid.x + ox, mid.y + oy, R * .7, reach, col, strength, 2.5);
      };
      wisp(st.second, .42 * k, 0, 0, 0, 1);
      gas.forEach((col, i) => wisp(col, (.62 - .03 * i) * k, i * .9, .55 + .17 * i * (i % 2 === 0 ? 1 : -1), .34 + .05 * i, 1 + .04 * i));
      ctx.restore();

      if (this.look === 'butler') this.tie(c, R);

      // Body: a dark glass ball with broad, smooth colour inside and a thick frosted rim.
      circle(c.x, c.y, r); ctx.fillStyle = rgba(st.deep, 1); ctx.fill();
      ctx.save();
      circle(c.x, c.y, r); ctx.clip();
      radial(c.x - r * .2, c.y - r * .85, 0, r * 1.5, st.wash1, .8, 1.15);
      radial(c.x + r * .55, c.y + r * .75, 0, r * 1.45, st.wash2, .85, 1.15);
      ctx.fillStyle = 'rgba(255,255,255,.035)'; ctx.fillRect(c.x - r, c.y - r, r * 2, r * 2);
      ctx.restore();
      const rimW = r * .115;
      const rg = ctx.createLinearGradient(c.x - r, c.y - r, c.x + r, c.y + r);
      rg.addColorStop(0, rgba(mix(glow, [1, 1, 1], .25), .92));
      rg.addColorStop(.5, rgba(glow, .62));
      rg.addColorStop(1, rgba(mix(st.third, glow, .5), .5));
      ctx.lineWidth = rimW; ctx.strokeStyle = rg; circle(c.x, c.y, r - rimW / 2); ctx.stroke();
      ctx.lineWidth = r * .012; ctx.strokeStyle = 'rgba(255,255,255,.07)'; circle(c.x, c.y, r - rimW); ctx.stroke();

      this.cheeks(c, r, p, glow);
      this.face(c, r, p, st);
      this.marks(c, r, p);
      if (this.look === 'commander') this.cap(c, R);
      this.sparkles(c, R, t, p, st);
    }

    face(c, r, p, st) {
      const ctx = this.ctx;
      const w = r * .30, h = r * .58;
      const mx = p.gx * r * .24, my = p.gy * r * .17;
      const cx = c.x + p.gx * r * .07, cy = c.y + p.gy * r * .05 - r * .02;
      for (const side of [-1, 1]) {
        const open = side < 0 ? p.openL : p.openR;
        const squeeze = 1 - .2 * Math.abs(p.gx) * (side * p.gx > 0 ? 1 : .4);
        const ew = w * squeeze;
        const eh = Math.max(r * .075 * (1 - .3 * p.anger), h * p.height * Math.min(open, 1.3));
        ctx.save();
        ctx.translate(cx + side * r * .30 + mx, cy + my);
        ctx.rotate(side * p.tilt);
        const pill = () => { ctx.beginPath(); ctx.roundRect(-ew / 2, -eh / 2, ew, eh, Math.min(ew, eh) / 2); };
        // A soft light round the eye.
        ctx.save(); ctx.filter = `blur(${(r * .07).toFixed(1)}px)`; ctx.fillStyle = rgba(st.glow, .12 * (1 - p.smile)); pill(); ctx.fill(); ctx.restore();
        // The eye. A smile cuts a rising curve into its lower edge, so the bar bends into an arch.
        pill(); ctx.clip();
        if (p.smile > .01) {
          ctx.beginPath(); ctx.rect(-ew * 2, -eh * 2, ew * 4, eh * 4);
          ctx.ellipse(0, eh * (.5 - .62 * p.smile) + eh * .55, ew * 1.1, eh * .55, 0, 0, Math.PI * 2);
          ctx.clip('evenodd');
        }
        const g = ctx.createLinearGradient(0, -eh / 2, 0, eh / 2);
        g.addColorStop(0, rgba(mix(st.glow, [1, 1, 1], .55), .94));
        g.addColorStop(1, rgba(mix(st.glow, [.7, .7, .85], .3), .86));
        ctx.fillStyle = g; ctx.fillRect(-ew, -eh, ew * 2, eh * 2);
        ctx.restore();
      }
    }

    marks(c, r, p) {
      const ctx = this.ctx, line = r * .04;
      const cx = c.x + p.gx * r * .07, cy = c.y + p.gy * r * .05 - r * .02;
      ctx.lineCap = 'round';
      const strong = Math.max(p.anger, p.lift);
      if (strong > .02) {
        for (const side of [-1, 1]) {
          ctx.save();
          ctx.translate(cx + side * r * .30 + p.gx * r * .24, cy - r * .40 - p.lift * r * .10 + p.anger * r * .13 + p.gy * r * .17);
          ctx.rotate(-side * (p.anger * .5 - p.lift * .12));
          ctx.strokeStyle = `rgba(255,255,255,${.9 * Math.min(1, strong * 1.4)})`; ctx.lineWidth = line;
          ctx.beginPath(); ctx.moveTo(-r * .19, 0); ctx.lineTo(r * .19, 0); ctx.stroke();
          ctx.restore();
        }
      }
      if (p.anger > .05) {
        const mx = c.x + r * .72, my = c.y - r * .68, rad = r * .17;
        ctx.strokeStyle = `rgba(255,255,255,${.9 * p.anger})`; ctx.lineWidth = line * .9;
        for (let i = 0; i < 4; i++) {
          const a = i * Math.PI / 2 + Math.PI / 4;
          ctx.beginPath(); ctx.arc(mx + Math.cos(a) * rad * .9, my + Math.sin(a) * rad * .9, rad * .8, a + Math.PI - .9, a + Math.PI + .9); ctx.stroke();
        }
      }
      if (p.alert > .02) {
        ctx.strokeStyle = `rgba(255,255,255,${.85 * p.alert})`; ctx.lineWidth = line * 1.1;
        for (let i = 0; i < 5; i++) {
          const a = -Math.PI / 2 + (i - 2) * .42;
          const from = r * (1.16 + .1 * (1 - p.alert)), to = r * (1.2 + .18 * p.alert + (i % 2 === 0 ? .08 : 0));
          ctx.beginPath(); ctx.moveTo(c.x + Math.cos(a) * from, c.y + Math.sin(a) * from); ctx.lineTo(c.x + Math.cos(a) * to, c.y + Math.sin(a) * to); ctx.stroke();
        }
      }
    }

    cheeks(c, r, p) {
      if (this.look !== 'calm' || p.blush < .01) return;
      const ctx = this.ctx;
      for (const side of [-1, 1]) {
        const x = c.x + side * r * .52 + p.gx * r * .1, y = c.y + r * .30 + p.gy * r * .06, rad = r * .26;
        ctx.save(); ctx.translate(x, y); ctx.scale(1, .7);
        const g = ctx.createRadialGradient(0, 0, 0, 0, 0, rad);
        this.fade(g, [1, .55, .68], .95 * p.blush);
        ctx.fillStyle = g; ctx.beginPath(); ctx.arc(0, 0, rad, 0, Math.PI * 2); ctx.fill(); ctx.restore();
        ctx.strokeStyle = `rgba(255,255,255,${.7 * p.blush})`; ctx.lineWidth = r * .025; ctx.lineCap = 'round';
        for (let k = 0; k < 3; k++) {
          const lx = x - rad * .3 + k * rad * .3;
          ctx.beginPath(); ctx.moveTo(lx, y + rad * .14); ctx.lineTo(lx + rad * .12, y - rad * .08); ctx.stroke();
        }
      }
    }

    cap(c, R) {
      const ctx = this.ctx, gold = 'rgb(250,199,71)';
      ctx.beginPath(); ctx.moveTo(c.x - R * .9, c.y - R * .5);
      ctx.bezierCurveTo(c.x - R * .95, c.y - R * 1.3, c.x + R * .95, c.y - R * 1.3, c.x + R * .9, c.y - R * .5); ctx.closePath();
      ctx.fillStyle = 'rgb(33,8,13)'; ctx.fill(); ctx.strokeStyle = 'rgba(255,255,255,.25)'; ctx.lineWidth = 1; ctx.stroke();
      ctx.beginPath(); ctx.roundRect(c.x - R * .94, c.y - R * .62, R * 1.88, R * .2, R * .06);
      ctx.fillStyle = 'rgb(51,13,18)'; ctx.fill(); ctx.strokeStyle = gold; ctx.lineWidth = Math.max(1, R * .03); ctx.stroke();
      const sx = c.x, sy = c.y - R * .86, sr = R * .19;
      ctx.beginPath();
      for (let i = 0; i < 10; i++) {
        const a = -Math.PI / 2 + i * Math.PI / 5, rad = i % 2 === 0 ? sr : sr * .42;
        const x = sx + Math.cos(a) * rad, y = sy + Math.sin(a) * rad;
        if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
      }
      ctx.closePath(); ctx.fillStyle = gold; ctx.fill();
    }

    tie(c, R) {
      const ctx = this.ctx;
      ctx.beginPath();
      ctx.moveTo(c.x - R * .11, c.y + R); ctx.lineTo(c.x + R * .11, c.y + R); ctx.lineTo(c.x + R * .2, c.y + R * 1.38);
      ctx.lineTo(c.x, c.y + R * 1.58); ctx.lineTo(c.x - R * .2, c.y + R * 1.38); ctx.closePath();
      const g = ctx.createLinearGradient(c.x - R * .2, c.y + R, c.x + R * .2, c.y + R * 1.5);
      g.addColorStop(0, 'rgb(158,31,46)'); g.addColorStop(1, 'rgb(128,23,36)');
      ctx.fillStyle = g; ctx.fill();
      ctx.beginPath(); ctx.roundRect(c.x - R * .13, c.y + R * .93, R * .26, R * .16, R * .06);
      ctx.fillStyle = 'rgb(179,36,51)'; ctx.fill(); ctx.strokeStyle = 'rgba(255,255,255,.25)'; ctx.lineWidth = 1; ctx.stroke();
    }

    /* The little lights. While she speaks or thinks they glide into one straight row below her and dance:
       with her voice when she speaks, in a slow gentle wave when she thinks. */
    sparkles(c, R, t, p, st) {
      const ctx = this.ctx, g = p.dots * p.dots * (3 - 2 * p.dots);
      for (let i = 0; i < 7; i++) {
        const f = i, a = f * .9 + (this.calm ? 0 : t * (.05 + .02 * f));
        const d = R * (1.2 + .28 * (f % 3) / 2);
        const ox = c.x + Math.cos(a) * d, oy = c.y + Math.sin(a) * d * .9;
        const rx = c.x + (f - 3) * R * .2, ry = c.y + R * 1.58;
        const x = ox + (rx - ox) * g, y = oy + (ry - oy) * g;
        const tw = this.calm ? .5 : .5 + .5 * Math.sin(t * (.8 + f * .3) + f);
        const s = 1.2 + .4 * (f % 3);
        const loud = .3 + .7 * p.energy;
        const talk = (.5 + .5 * Math.sin(t * 7.5 + f * 1.3)) * loud;
        const think = .5 + .5 * Math.sin(t * 2.4 - f * .8);
        const wave = this.calm ? .4 : talk * p.speak + think * .7 * (1 - p.speak);
        const w = s * 2 * (1 + .35 * g), bob = g * R * (.03 + .16 * wave);
        ctx.fillStyle = (i % 2 === 0 ? rgba(st.spark, 1) : 'rgb(255,255,255)');
        ctx.globalAlpha = clamp(((.35 + .6 * tw) * (.6 + .4 * p.aura)) * (1 - g) + .9 * g, 0, 1);
        ctx.beginPath(); ctx.arc(x, y - bob, w / 2, 0, Math.PI * 2); ctx.fill();
        ctx.globalAlpha = 1;
      }
    }
  }

  window.LaraOrb = Orb;
})();
