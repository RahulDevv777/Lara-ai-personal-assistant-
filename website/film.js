/* The demo films: short, scripted scenes on an illustrated Mac desktop. Not screen recordings. A scene is a list of timed steps;
   one clock drives them all, so pausing really pauses. */
(function () {
  'use strict';
  const $ = (s, r) => (r || document).querySelector(s);
  const desk = $('#desk'), bubYou = $('#bubYou'), bubHer = $('#bubHer'), micdot = $('#micdot'), playbtn = $('#playbtn'), playicon = $('#playicon');
  const stagesEl = document.querySelectorAll('#stages li'), narr = document.getElementById('narr');
  const chapters = Array.from(document.querySelectorAll('.ch'));
  if (!desk) return;
  let orb = null;

  /* ---------- little helpers the scenes use ---------- */
  const typing = [];   // {el, text, start, dur}
  let T = 0;           // scene time in ms
  const showBub = (el, text) => { el.textContent = text; el.hidden = false; el.style.animation = 'none'; void el.offsetWidth; el.style.animation = ''; };
  const hideBubs = () => { bubYou.hidden = true; bubHer.hidden = true; };
  const act = (a) => { if (orb) orb.setActivity(a); };
  const talking = { on: false, next: 0 };

  // Plain words under the screen: what is happening right now.
  const doing = ['She opens the video app and finds jazz.', 'She writes the message and waits for your yes.', 'She reads your calendar, then writes to it.', 'She builds the table for you.', 'She moves the files herself while you watch.', 'She looks at your screen and circles what you asked about.', 'She sends a helper to research while you carry on.', 'She starts a timer and watches where you wander.', 'She drafts the email and asks before she sends it.', 'She keeps the fact and finds it again later.'];
  const said = ['She tells you out loud what she did.', 'She tells you it is sent.', 'She tells you what she found.', 'She tells you what she made.', 'She tells you it is done.', 'She tells you what it is.', 'She tells you the helper is working.', 'She tells you focus is on.', 'She asks for your yes first, then sends.', 'She tells you it is saved.'];
  const stage = (n) => {
    stagesEl.forEach((li, k) => { li.classList.toggle('on', k === n); li.classList.toggle('done', k < n); });
    if (!narr) return;
    narr.textContent = [ 'You speak. Right Shift, then your words.', 'She works out what you want.', doing[cur], said[cur] ][n];
  };
  const api = {
    you(text) { stage(0); showBub(bubYou, text); bubHer.hidden = true; micdot.classList.add('on'); act('listening'); talking.on = true; },
    think() { stage(1); micdot.classList.remove('on'); bubYou.hidden = false; act('thinking'); talking.on = false; if (orb) orb.level = 0; },
    her(text) { stage(3); showBub(bubHer, text); micdot.classList.remove('on'); act('speaking'); talking.on = true; },
    calm() { act('idle'); talking.on = false; if (orb) orb.level = 0; micdot.classList.remove('on'); },
    clear() { hideBubs(); api.calm(); },
    feel(n) { if (orb) orb.feel(n); },
    win(id, cls, html) {
      const w = document.createElement('div');
      stage(2);
      w.className = 'win'; w.id = id; w.style.cssText = cls; w.innerHTML = html; desk.appendChild(w);
      requestAnimationFrame(() => requestAnimationFrame(() => w.classList.add('in')));
      return w;
    },
    add(sel, cls) { const e = $(sel, desk); if (e) e.classList.add(cls || 'in'); },
    type(sel, text, dur) { const e = $(sel, desk); if (e) typing.push({ el: e, text, start: T, dur }); },
    cursor(x, y) { let c = $('.cursor', desk); if (!c) { c = document.createElement('div'); c.className = 'cursor'; desk.appendChild(c); } c.style.left = x + '%'; c.style.top = y + '%'; requestAnimationFrame(() => c.classList.add('on')); },
    cursorOff() { const c = $('.cursor', desk); if (c) c.classList.remove('on'); },
    wipe() { desk.innerHTML = ''; typing.length = 0; }
  };

  const chrome = (title) => `<div class="tb"><i></i><i></i><i></i><em>${title}</em></div>`;

  /* ---------- the five scenes ---------- */
  const scenes = [
    { // 0 play something
      length: 9800,
      steps: [
        [200,  () => api.you('Play some jazz.')],
        [1700, () => api.think()],
        [2300, () => { api.win('w1', 'left:7%;top:12%;width:58%;', chrome('Videos') + '<div class="bd"><div class="search"><span id="q"></span><span class="caret"></span></div><div class="thumbs"><div class="thumb"></div><div class="thumb"></div><div class="thumb"></div></div><div class="ln m"></div><div class="ln s"></div></div>'); }],
        [2900, () => api.type('#q', 'jazz', 700)],
        [3900, () => api.add('.thumb:nth-child(1)')],
        [4150, () => api.add('.thumb:nth-child(2)')],
        [4400, () => api.add('.thumb:nth-child(3)')],
        [5300, () => api.add('.thumb:nth-child(1)', 'pick')],
        [5600, () => api.her('Playing jazz for you.')],
        [8600, () => api.clear()]
      ]
    },
    { // 1 send a message
      length: 11800,
      steps: [
        [200,  () => api.you("Message Mom: I'll be late.")],
        [1800, () => api.think()],
        [2500, () => api.her('To Mom, by iMessage: "I\'ll be late." Send it?')],
        [5600, () => api.you('Yes.')],
        [6500, () => { bubHer.hidden = true; api.win('w2', 'left:8%;top:10%;width:46%;', chrome('Messages: Mom') + '<div class="bd"><div class="chat"><div class="msg them in">Where are you?</div><div class="msg" id="m1">I\'ll be late.<small>Delivered</small></div></div></div>'); }],
        [7300, () => api.add('#m1')],
        [7800, () => { api.her('Sent.'); }],
        [10500, () => api.clear()]
      ]
    },
    { // 2 plan my day
      length: 14000,
      steps: [
        [200,  () => api.you("What's on today?")],
        [1500, () => api.think()],
        [2100, () => api.win('w3', 'right:14%;top:8%;width:44%;', chrome('Calendar: Today') + '<div class="bd"><div class="evt"><b>10:00</b><span>Team call</span></div><div class="evt"><b>12:30</b><span>Lunch</span></div><div class="evt"><b>15:00</b><span>Dentist</span></div><div class="evt" id="e4"><b>18:00</b><span>Run</span></div></div>')],
        [2700, () => api.add('.evt:nth-child(1)')],
        [3000, () => api.add('.evt:nth-child(2)')],
        [3300, () => api.add('.evt:nth-child(3)')],
        [3700, () => api.her('Three things: a call at ten, lunch at half past twelve, the dentist at three.')],
        [8400, () => api.you('Add a run at six.')],
        [9500, () => api.think()],
        [10000, () => { api.add('#e4'); api.add('#e4', 'new'); }],
        [10300, () => api.her('Added. A run at six.')],
        [13000, () => api.clear()]
      ]
    },
    { // 3 table
      length: 10400,
      steps: [
        [200,  () => api.you('Compare the two plans.')],
        [1600, () => api.think()],
        [2300, () => api.win('w4', 'left:14%;top:12%;width:50%;', chrome('Plans') + '<div class="bd"><table class="tb2" id="tb"><tr><th>Plan</th><th>Price</th><th>Storage</th></tr><tr><td>Basic</td><td>$5</td><td>50 GB</td></tr><tr><td>Plus</td><td class="g">$9</td><td class="g">200 GB</td></tr><tr><td>Pro</td><td>$15</td><td>1 TB</td></tr></table></div>')],
        [2900, () => api.add('#tb')],
        [3700, () => api.her('Here they are. Plus is the best value.')],
        [9200, () => api.clear()]
      ]
    },
    { // 4 take over
      length: 13400,
      steps: [
        [200,  () => api.you('Take over and tidy my Downloads.')],
        [1800, () => api.think()],
        [2400, () => api.her("Starting. Tap Right Shift any time to stop me.")],
        [3600, () => api.win('w5', 'left:8%;top:10%;width:56%;', chrome('Downloads') + '<div class="bd"><div class="files" id="fl"><div class="file">notes.txt</div><div class="file d">photo.png</div><div class="file p">trip.jpg</div><div class="file">plan.pdf</div><div class="file d">scan.png</div><div class="file">todo.txt</div><div class="file p">cat.jpg</div><div class="file">bill.pdf</div></div><div class="folders"><div class="folder" id="f1">Documents</div><div class="folder" id="f2">Images</div></div></div>')],
        [4400, () => api.cursor(18, 30)],
        [5000, () => { const f = desk.querySelectorAll('.file'); f[0].style.opacity = '.12'; f[0].style.transform = 'translateY(70px) scale(.7)'; api.add('#f1', 'hit'); }],
        [5500, () => { api.cursor(32, 30); const f = desk.querySelectorAll('.file'); f[1].style.opacity = '.12'; f[1].style.transform = 'translateY(70px) scale(.7)'; $('#f1', desk).classList.remove('hit'); api.add('#f2', 'hit'); }],
        [6100, () => { api.cursor(46, 30); const f = desk.querySelectorAll('.file'); f[2].style.opacity = '.12'; f[2].style.transform = 'translateY(70px) scale(.7)'; }],
        [6700, () => { api.cursor(18, 42); const f = desk.querySelectorAll('.file'); f[3].style.opacity = '.12'; f[3].style.transform = 'translateY(70px) scale(.7)'; $('#f2', desk).classList.remove('hit'); api.add('#f1', 'hit'); }],
        [7300, () => { api.cursor(32, 42); const f = desk.querySelectorAll('.file'); f[4].style.opacity = '.12'; f[4].style.transform = 'translateY(70px) scale(.7)'; $('#f1', desk).classList.remove('hit'); api.add('#f2', 'hit'); }],
        [7900, () => { api.cursor(18, 42); const f = desk.querySelectorAll('.file'); f[5].style.opacity = '.12'; f[5].style.transform = 'translateY(70px) scale(.7)'; $('#f2', desk).classList.remove('hit'); api.add('#f1', 'hit'); }],
        [8500, () => { const f = desk.querySelectorAll('.file'); f[6].style.opacity = '.12'; f[7].style.opacity = '.12'; f[6].style.transform = f[7].style.transform = 'translateY(70px) scale(.7)'; }],
        [9300, () => { api.cursorOff(); desk.querySelectorAll('.folder').forEach((f) => f.classList.remove('hit')); api.her('Done. Eight files sorted into two folders.'); }],
        [12400, () => api.clear()]
      ]
    },
    { // 5 read my screen
      length: 11800,
      steps: [
        [200,  () => api.you("What's this setting on my screen?")],
        [1700, () => api.think()],
        [2300, () => api.win('w6', 'left:8%;top:9%;width:52%;', chrome('Settings') + '<div class="bd"><div class="setrow"><span>Bluetooth</span><i class="sw on"></i></div><div class="setrow" id="wf"><span>Wi-Fi</span><i class="sw on"></i></div><div class="setrow"><span>Focus</span><i class="sw"></i></div><div class="setrow"><span>Battery</span><em>82%</em></div><div class="ringmark" id="rm"></div></div>')],
        [3600, () => { const r = $('#rm', desk), w = $('#wf', desk); if (r && w) { r.style.left = w.offsetLeft - 6 + 'px'; r.style.top = w.offsetTop - 4 + 'px'; r.style.width = w.offsetWidth + 12 + 'px'; r.style.height = w.offsetHeight + 8 + 'px'; r.classList.add('in'); } }],
        [4100, () => api.her('That is the Wi-Fi switch. It is on.')],
        [8300, () => api.you('Turn it off.')],
        [9200, () => { api.think(); const s = desk.querySelectorAll('.sw')[1]; if (s) s.classList.remove('on'); }],
        [9800, () => api.her('Wi-Fi is off.')],
        [11000, () => api.clear()]
      ]
    },
    { // 6 research with a helper
      length: 15000,
      steps: [
        [200,  () => api.you('Find me the best budget laptop.')],
        [1700, () => api.think()],
        [2300, () => api.win('w7', 'left:7%;top:9%;width:50%;', chrome('Helpers') + '<div class="bd"><div class="helper"><i class="on"></i><b>Researcher</b><span>comparing laptops</span></div><div class="helper"><i></i><b>Organizer</b><span>waiting</span></div><div class="helper"><i></i><b>Maker</b><span>waiting</span></div></div>')],
        [3000, () => api.add('.helper:nth-child(1)', 'run')],
        [3300, () => api.her('I sent a researcher. Carry on. I will tell you when it is done.')],
        [7600, () => api.clear()],
        [9500, () => { const h = $('.helper:nth-child(1)', desk); if (h) { h.classList.add('fin'); h.querySelector('span').textContent = 'done'; } api.win('t7', 'right:4%;top:46%;width:36%;', '<div class="bd"><div class="toast"><b>Researcher is done</b><span>3 laptops compared</span></div></div>'); }],
        [10200, () => api.her('The researcher is done. I compared three laptops. The middle one is the best value.')],
        [14000, () => api.clear()]
      ]
    },
    { // 7 focus
      length: 14400,
      steps: [
        [200,  () => api.you('Focus for twenty-five minutes.')],
        [1700, () => api.think()],
        [2300, () => api.win('w8', 'left:30%;top:9%;width:36%;', chrome('Focus') + '<div class="bd" style="display:grid;place-items:center;padding:1.4em"><div class="tring"><b id="tm">25:00</b></div></div>')],
        [3200, () => api.her('Focus is on. I will nudge you if you drift.')],
        [6200, () => { const t = $('#tm', desk); if (t) t.textContent = '24:12'; api.clear(); }],
        [8000, () => { const t = $('#tm', desk); if (t) t.textContent = '19:40'; api.win('t8', 'right:4%;top:40%;width:38%;', '<div class="bd"><div class="toast"><b>You opened a video site</b><span>Back to work?</span></div></div>'); }],
        [8600, () => api.her('You drifted to a video site. Shall we get back to it?')],
        [11800, () => api.you('Yes.')],
        [12500, () => { api.her('Good. Twenty minutes left.'); }],
        [13800, () => api.clear()]
      ]
    },
    { // 8 email, asks first
      length: 15800,
      steps: [
        [200,  () => api.you('Email Sam the report.')],
        [1500, () => api.think()],
        [2200, () => api.win('w9', 'left:8%;top:8%;width:56%;', chrome('New message') + '<div class="bd"><div class="mrow"><em>To</em><span>Sam</span></div><div class="mrow"><em>Subject</em><span id="sj"></span></div><div class="mbody"><span id="mb"></span></div></div>')],
        [2800, () => api.type('#sj', 'The report', 600)],
        [3700, () => api.type('#mb', 'Hi Sam, here is the report we talked about. Tell me if anything is missing.', 1800)],
        [6200, () => api.her('To Sam, about the report. Shall I send it?')],
        [9800, () => api.you('Yes, send it.')],
        [11000, () => { api.think(); const w = $('#w9', desk); if (w) w.style.opacity = '.4'; }],
        [11800, () => api.her('Sent.')],
        [14500, () => api.clear()]
      ]
    },
    { // 9 remember
      length: 12800,
      steps: [
        [200,  () => api.you("Remember my mom's birthday is May third.")],
        [1900, () => api.think()],
        [2500, () => api.win('w10', 'left:12%;top:10%;width:44%;', chrome('Memory') + '<div class="bd"><div class="mem"><span>Mom\'s birthday</span><b>May 3</b></div><div class="mem old"><span>Gym day</span><b>Tuesday</b></div></div>')],
        [3000, () => api.add('.mem:nth-child(1)')],
        [3500, () => api.her('Saved. Mom\'s birthday is May third.')],
        [6500, () => api.you("When is Mom's birthday?")],
        [8000, () => api.think()],
        [8600, () => { const m = $('.mem:nth-child(1)', desk); if (m) m.classList.add('hit'); api.her('May third. That is in five months.'); }],
        [11800, () => api.clear()]
      ]
    }
  ];


  /* ---------- the clock ---------- */
  let cur = 0, idx = 0, playing = false, wanted = true, last = null, visible = false, userPaused = false;

  function load(i, autoplay) {
    cur = i; idx = 0; T = 0; last = null;
    api.wipe(); hideBubs(); api.calm();
    stagesEl.forEach((li) => li.classList.remove('on', 'done'));
    chapters.forEach((c, k) => { const on = k === i; c.classList.toggle('on', on); c.setAttribute('aria-selected', on); c.style.setProperty('--p', 0); });
    if (autoplay !== false) play();
  }
  function play() { playing = true; last = null; setIcon(); }
  function pause() { playing = false; setIcon(); }
  function setIcon() {
    playicon.setAttribute('d', playing ? 'M8 5v14M16 5v14' : 'M8 5l11 7-11 7V5Z');
    playicon.setAttribute('fill', playing ? 'none' : 'currentColor');
    playbtn.setAttribute('aria-label', playing ? 'Pause the demo' : 'Play the demo');
  }

  function frame(ms) {
    requestAnimationFrame(frame);
    if (!playing || !visible) { last = null; return; }
    if (last === null) last = ms;
    const dt = Math.min(ms - last, 100); last = ms; T += dt;
    const sc = scenes[cur];
    while (idx < sc.steps.length && sc.steps[idx][0] <= T) { sc.steps[idx][1](); idx++; }
    // typing
    for (const t of typing) { const p = Math.min(1, (T - t.start) / t.dur); t.el.textContent = t.text.slice(0, Math.ceil(p * t.text.length)); }
    // fake voice level while she or you talk
    if (orb) { if (talking.on && T > talking.next) { orb.level = .22 + Math.random() * .6; talking.next = T + 110; } }
    chapters[cur].style.setProperty('--p', Math.min(1, T / sc.length));
    if (T >= sc.length) load((cur + 1) % scenes.length);
  }

  chapters.forEach((c) => c.addEventListener('click', () => { userPaused = false; load(+c.dataset.i); }));
  playbtn.addEventListener('click', () => { if (playing) { userPaused = true; pause(); } else { userPaused = false; play(); } });

  const mac = $('#mac');
  if ('IntersectionObserver' in window) {
    new IntersectionObserver((es) => es.forEach((e) => { visible = e.isIntersecting; if (!visible) last = null; }), { threshold: .35 }).observe(mac);
  } else { visible = true; }

  // A clock on the menu bar.
  const clock = $('#clock');
  const tick = () => { const d = new Date(); if (clock) clock.textContent = d.getHours() + ':' + String(d.getMinutes()).padStart(2, '0'); };
  tick(); setInterval(tick, 20000);

  window.LaraFilm = {
    start(o, reduce) {
      orb = o;
      load(0, !reduce);
      if (reduce) pause();
      requestAnimationFrame(frame);
    }
  };
})();
