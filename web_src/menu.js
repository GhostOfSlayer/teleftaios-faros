// The menu around the game: pause, how to play, settings, progress, comments, privacy,
// install, offline and update. The game talks to it through window.farosShell.
(() => {
  const VERSION = window.FAROS_VERSION, CFG = window.FAROS_CONFIG || {};
  const test = location.hash.startsWith('#test');
  const store = {
    get(k, d) { try { const v = JSON.parse(localStorage.getItem(k)); return v ?? d; } catch (e) { return d; } },
    set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); return true; } catch (e) { return false; } }
  };
  const settings = Object.assign({ lang: null, vol: 100, music: 100, effects: 100, captions: false, edge: false, buzz: true, size: 1 }, store.get('faros.settings', {}));
  // the first language is the one of the device, until the player chooses
  if (!settings.lang) { settings.lang = /^el\b/i.test((navigator.languages || [])[0] || navigator.language || '') ? 'el' : 'en'; store.set('faros.settings', settings); }
  const lang = () => store.get('faros.settings', {}).lang || settings.lang || 'en';

  // ---- what happened lately, for comments ----
  const moves = [], errors = [], t0 = Date.now();
  const keep = (list, what, n) => { list.push(Math.round((Date.now() - t0) / 1000) + 's ' + String(what).slice(0, 200)); if (list.length > n) list.shift(); };
  addEventListener('error', e => keep(errors, e.message + ' ' + (e.filename || '').split('/').pop() + ':' + e.lineno, 10));
  addEventListener('unhandledrejection', e => keep(errors, e.reason && e.reason.message || e.reason, 10));
  const consoleError = console.error.bind(console);
  console.error = (...a) => { keep(errors, a.join(' '), 10); consoleError(...a); };

  // ---- comments: one report, one question of a Google Form ----
  // the link to the form as Google gives it, turned into the address that takes answers
  const formUrl = CFG.feedback && CFG.feedback.url && CFG.feedback.url.replace(/\/(viewform|formResponse).*$/, '') + '/formResponse';
  const formOpen = !!(formUrl && CFG.feedback.field);
  const send = report => navigator.onLine === false ? Promise.reject(new Error('offline')) :
    fetch(formUrl, { method: 'POST', mode: 'no-cors', body: new URLSearchParams({ [CFG.feedback.field]: report }) });
  let night = 1;                                       // the one being played

  // ---- counting with GoatCounter: visits and names of events, no cookie, no words of the player ----
  const code_ = CFG.goatcounter || '';
  const counting = () => !test && /^[a-z0-9-]+$/i.test(code_) && location.protocol !== 'file:' &&
    !/^(localhost|.*\.localhost|127\.|0\.0\.0\.0|\[::1\])/.test(location.hostname) && navigator.onLine !== false &&
    ![navigator.doNotTrack, window.doNotTrack].some(v => v === '1' || v === 'yes');
  // nothing leaves the device unless the player has pressed "Fine": no answer means no.
  // Before 2.0 silence was taken as a yes, so only a "no" from back then still counts.
  const consent = () => store.get('faros.consent', store.get('faros.settings', {}).stats === false ? false : null);
  let waiting = [];
  const sending = new Set();
  // without a name it is a visit; with a name, an event that counts once on each device
  const count = event => {
    try {
      if (!counting()) return;
      if (consent() === null) return void waiting.push(event);
      if (!consent()) return;
      if (event && (sending.has(event) || store.get('faros.counted', []).includes(event))) return;
      const q = new URLSearchParams(event ? { p: event, t: event, e: 'true' } : { p: location.pathname, t: 'Τελευταίος Φάρος' });
      q.set('rnd', Math.random().toString(36).slice(2, 7));
      if (event) sending.add(event);
      fetch(`https://${code_}.goatcounter.com/count?${q}`, { mode: 'no-cors', credentials: 'omit', referrerPolicy: 'no-referrer' })
        .then(() => { if (event) store.set('faros.counted', [...store.get('faros.counted', []), event]); })
        .catch(() => {})
        .finally(() => sending.delete(event));
    } catch (e) {}                                     // counting never gets in the way of the game
  };
  const told = yes => {
    store.set('faros.consent', yes); note.hidden = true;
    const kept = waiting.splice(0);                    // this visit, held back on the device until now
    if (yes) kept.forEach(count);
  };

  // ---- words ----
  const W = {
    el: { title: 'Τελευταίος Φάρος', lamp: 'Ανάβει η λάμπα…', failed0: 'Δεν άνοιξε το παιχνίδι: ', menu: 'Μενού', paused: 'Παύση', go: 'Συνέχεια', again: 'Ξανά από την αρχή της νύχτας', againText: 'Η νύχτα που παίζεις θα ξαναρχίσει. Οι προηγούμενες μένουν όπως είναι.', againYes: 'Ναι, από την αρχή', how: 'Πώς παίζεται', settings: 'Ρυθμίσεις', comments: 'Σχόλια', privacy: 'Απόρρητο', back: 'Πίσω',
      lang: 'Γλώσσα', vol: 'Ένταση ήχου', music: 'Μουσική', effects: 'Ήχοι', captions: 'Λεζάντες ήχων', edge: 'Έντονο όριο φωτός', buzz: 'Δόνηση', on: 'Ναι', off: 'Όχι', nobuzz: 'Αυτή η συσκευή δεν υποστηρίζει δόνηση.', size: 'Γράμματα', s1: 'Κανονικά', s2: 'Μεγάλα', s3: 'Πολύ μεγάλα',
      progress: 'Πρόοδος', saved: 'Αποθηκεύεται μόνη της σε κάθε βήμα, σε αυτή τη συσκευή.', exp: 'Εξαγωγή', imp: 'Εισαγωγή', del: 'Διαγραφή',
      expText: 'Κράτησε αυτόν τον κωδικό. Με αυτόν συνεχίζεις σε άλλη συσκευή.', copy: 'Αντιγραφή', copied: 'Αντιγράφηκε.', nocopy: 'Δεν αντιγράφηκε. Διάλεξέ το με το χέρι.', file: 'Αποθήκευση σε αρχείο',
      impText: 'Επικόλλησε τον κωδικό ή διάλεξε το αρχείο. Η τωρινή πρόοδος θα αντικατασταθεί.', pick: 'Διάλεξε αρχείο', load: 'Φόρτωσέ το', bad: 'Αυτό δεν είναι κωδικός του παιχνιδιού.',
      delText: 'Να σβηστεί όλη η πρόοδος; Νύχτες, τέλη και αναμμένα μέρη. Δεν γίνεται αναίρεση.', delYes: 'Ναι, διάγραψέ τη', cancel: 'Άκυρο',
      app: 'Εφαρμογή', install: 'Εγκατάσταση στο κινητό', installed: 'Το παιχνίδι είναι εγκατεστημένο.', ios: 'Σε iPhone: πάτα το κουμπί κοινοποίησης στο Safari και μετά «Προσθήκη στην οθόνη Αφετηρίας».', manual: 'Άνοιξε το μενού του browser και διάλεξε «Εγκατάσταση» ή «Προσθήκη στην αρχική οθόνη».', offline: 'Μετά το πρώτο άνοιγμα παίζει και χωρίς internet.',
      update: 'Έλεγχος για νέα έκδοση', checking: 'Ψάχνω…', latest: 'Έχεις την τελευταία έκδοση.', ready: 'Υπάρχει νέα έκδοση. Θα συνεχίσεις από εκεί που είσαι.', apply: 'Ενημέρωση τώρα', noupdate: 'Δεν μπόρεσα να ελέγξω. Δοκίμασε όταν έχεις internet.', version: 'Έκδοση',
      howList: ['Πάτα κάπου για να περπατήσεις εκεί.', 'Οι χρυσοί κύκλοι δείχνουν ό,τι μπορείς να αγγίξεις.', 'Στο σχοινί του φάρου, σύρε αριστερά ή δεξιά για να στρέψεις το φως.', 'Ό,τι φωτίζεις γίνεται όπως ήταν παλιά. Ό,τι μένει στο σκοτάδι είναι ερείπιο.', 'Κάθε βάζο λάδι ανάβει ένα μόνο μέρος. Διάλεξε με ησυχία.', 'Το «?» πάνω αριστερά δίνει βοήθεια, λίγη λίγη.', 'Με πληκτρολόγιο: WASD για περπάτημα, βελάκια και Enter για τους κύκλους. Στο σχοινί, αριστερά και δεξιά, με Shift πιο αργά. H για βοήθεια, Esc για παύση.'],
      msg: 'Τι σου άρεσε, τι σε μπέρδεψε, τι χάλασε;', sends: 'Μαζί με το σχόλιο στέλνονται αυτά και τίποτα άλλο:', send: 'Στείλε', sent: 'Στάλθηκε. Ευχαριστώ!', failed: 'Δεν στάλθηκε. Έχεις internet;', empty: 'Γράψε πρώτα κάτι.', closed: 'Η αποστολή δεν έχει ανοίξει ακόμα. Μπορείς να τα αντιγράψεις και να τα στείλεις όπως θέλεις.', noname: 'Μην γράψεις στοιχεία σου αν δεν θέλεις να τα δούμε.',
      fComment: 'Σχόλιο', fVersion: 'Έκδοση', fLang: 'Γλώσσα', fDevice: 'Συσκευή', fScreen: 'Οθόνη', fProgress: 'Πρόοδος', fNight: 'παίζει τη νύχτα', fUnlocked: 'άνοιξε ως τη νύχτα', fLit: 'φώτισε', fEndings: 'τέλη', fErrors: 'Τελευταία λάθη κώδικα', fMoves: 'Τελευταίες κινήσεις', none: '(κανένα)',
      priv: ['Η πρόοδος και οι ρυθμίσεις μένουν μόνο στη συσκευή σου.', 'Δεν υπάρχουν cookies, διαφημίσεις ή λογαριασμοί.', 'Ανώνυμη μέτρηση με το GoatCounter, μόνο αν πατήσεις «Εντάξει»: επισκέψεις και ονόματα γεγονότων, όπως «τέλειωσε τη δεύτερη νύχτα», μία φορά ανά συσκευή. Χωρίς cookies και χωρίς κείμενό σου. Δεν μετράει αν έχεις ανοιχτό το Do Not Track.', 'Σχόλια στέλνονται μόνο όταν πατήσεις «Αποστολή», και βλέπεις πριν τι περιέχουν.', 'Τα σχόλια πηγαίνουν σε Google Form του δημιουργού. Η Google και το GoatCounter, όπως κάθε server, βλέπουν τη διεύθυνση IP σου.'],
      stats: 'Ανώνυμη μέτρηση', told: 'Να μετρήσουμε ανώνυμα ότι έπαιξες; Χωρίς όνομα και cookies.', ok: 'Εντάξει', no: 'Όχι', more: 'Δες το «Απόρρητο» στο μενού.' },
    en: { title: 'The Last Lighthouse', lamp: 'Lighting the lamp…', failed0: 'The game did not open: ', menu: 'Menu', paused: 'Paused', go: 'Continue', again: 'Start this night again', againText: 'The night you are playing will start again. The ones before it stay as they are.', againYes: 'Yes, start again', how: 'How to play', settings: 'Settings', comments: 'Comments', privacy: 'Privacy', back: 'Back',
      lang: 'Language', vol: 'Volume', music: 'Music', effects: 'Sounds', captions: 'Sound captions', edge: 'Strong edge of the light', buzz: 'Vibration', on: 'On', off: 'Off', nobuzz: 'This device does not support vibration.', size: 'Text', s1: 'Normal', s2: 'Large', s3: 'Very large',
      progress: 'Progress', saved: 'Saved by itself at every step, on this device.', exp: 'Export', imp: 'Import', del: 'Erase',
      expText: 'Keep this code. With it you can continue on another device.', copy: 'Copy', copied: 'Copied.', nocopy: 'Not copied. Select it by hand.', file: 'Save as a file',
      impText: 'Paste the code or choose the file. Your present progress will be replaced.', pick: 'Choose a file', load: 'Load it', bad: 'That is not a code from this game.',
      delText: 'Erase all progress? Nights, endings and places you lit. This cannot be undone.', delYes: 'Yes, erase it', cancel: 'Cancel',
      app: 'App', install: 'Install on this phone', installed: 'The game is installed.', ios: 'On iPhone: tap the share button in Safari, then “Add to Home Screen”.', manual: 'Open the browser menu and choose “Install” or “Add to home screen”.', offline: 'After the first visit it also plays without internet.',
      update: 'Check for a new version', checking: 'Looking…', latest: 'You have the latest version.', ready: 'A new version is ready. You will go on from where you are.', apply: 'Update now', noupdate: 'Could not check. Try again with internet.', version: 'Version',
      howList: ['Tap somewhere to walk there.', 'Gold rings show what you can touch.', 'At a lighthouse rope, drag left or right to turn the light.', 'What you light becomes as it once was. What stays dark is a ruin.', 'Each jar of oil lights one place only. Take your time choosing.', 'The “?” at the upper left gives help, a little at a time.', 'With a keyboard: WASD to walk, arrows and Enter for the rings. At a rope, left and right, slower with Shift. H for help, Esc pauses.'],
      msg: 'What did you like, what confused you, what broke?', sends: 'This is sent with your comment, and nothing else:', send: 'Send', sent: 'Sent. Thank you!', failed: 'Not sent. Are you online?', empty: 'Write something first.', closed: 'Sending is not open yet. You can copy everything and send it however you like.', noname: 'Do not write personal details unless you want us to see them.',
      fComment: 'Comment', fVersion: 'Version', fLang: 'Language', fDevice: 'Device', fScreen: 'Screen', fProgress: 'Progress', fNight: 'playing night', fUnlocked: 'opened up to night', fLit: 'lit', fEndings: 'endings', fErrors: 'Latest code errors', fMoves: 'Last moves', none: '(none)',
      priv: ['Progress and settings stay only on your device.', 'No cookies, ads or accounts.', 'Anonymous counting with GoatCounter, only if you press “Fine”: visits and names of events, such as “finished the second night”, once per device. No cookies and none of your words. Nothing is counted if Do Not Track is on.', 'Comments are sent only when you press “Send”, and you see first what they contain.', 'Comments go to the maker’s Google Form. Google and GoatCounter, like any server, see your IP address.'],
      stats: 'Anonymous counting', told: 'May we count anonymously that you played? No name, no cookies.', ok: 'Fine', no: 'No', more: 'See “Privacy” in the menu.' }
  };
  const t = k => W[lang()][k];

  function save(change) {
    Object.assign(settings, store.get('faros.settings', {}), change);
    store.set('faros.settings', settings);
    if (window.farosGame) farosGame.apply();
    dress();
  }

  // ---- building blocks ----
  const el = (tag, props, ...kids) => { const n = Object.assign(document.createElement(tag), props); n.append(...kids.flat().filter(k => k != null)); return n; };
  const btn = (text, onclick, cls = 'wide') => el('button', { type: 'button', className: cls, textContent: text, onclick });
  const p = (text, cls) => el('p', { textContent: text, className: cls || '' });
  const h = text => el('h3', { textContent: text });
  const choice = (name, value, options, set) => el('div', { className: 'row' }, el('span', { textContent: name }),
    options.map(([v, label]) => { const b = btn(label, () => { set(v); show(page, true); }, v === value ? 'on' : ''); b.setAttribute('aria-pressed', v === value); return b; }));
  const copy = async (text, said) => { try { await navigator.clipboard.writeText(text); said.textContent = t('copied'); } catch (e) { said.textContent = t('nocopy'); } };

  const gear = el('button', { id: 'fm-btn', type: 'button', textContent: '☰', hidden: true, onclick: () => open() });
  const sheet = el('div', { className: 'sheet' });
  const menu = el('div', { id: 'fm', hidden: true }, sheet);
  const note = el('div', { id: 'fm-note', hidden: true });
  // one tap changes the language; the button shows the one you would get
  const swap = el('button', { id: 'fm-lang', type: 'button', hidden: true, onclick: () => {
    save({ lang: lang() === 'en' ? 'el' : 'en' }); swap.blur(); document.getElementById('canvas').focus();
  } });
  let page = 'main', draft = '';
  sheet.setAttribute('role', 'dialog');

  function dress() {
    gear.setAttribute('aria-label', t('menu'));
    menu.style.setProperty('--k', settings.size);
    document.documentElement.lang = lang();
    document.title = t('title');
    swap.textContent = lang() === 'en' ? 'ΕΛ' : 'EN';
    swap.setAttribute('aria-label', lang() === 'en' ? 'Ελληνικά' : 'English');
    const load = document.getElementById('load');
    if (load) { load.querySelector('h1').textContent = t('title'); document.getElementById('msg').textContent = t('lamp'); }
    if (!note.hidden) notice();
  }
  function notice() {
    note.replaceChildren(el('span', { textContent: t('told') + ' ' + t('more') }), el('div', {}, btn(t('ok'), () => told(true), ''), btn(t('no'), () => told(false), '')));
  }
  function open(at = 'main') { menu.hidden = false; if (window.farosGame) farosGame.pause(true); show(at); }
  function close() { menu.hidden = true; document.activeElement.blur(); if (window.farosGame) farosGame.pause(false); document.getElementById('canvas').focus(); }

  // ---- progress ----
  const FRESH = { unlocked: 1, lit: [], ever: [], endings: [], crank: false, mid: {} };
  const code = () => btoa(JSON.stringify({ game: 'faros', save: store.get('faros.save', FRESH) }));
  function read(text) {
    try {
      const d = JSON.parse(atob(text.trim())), s = d.save, list = a => Array.isArray(a) && a.every(x => typeof x === 'string' && x.length < 30) && a.length < 50;
      if (d.game !== 'faros' || !Number.isInteger(s.unlocked) || s.unlocked < 1 || s.unlocked > 4 || !list(s.lit) || !list(s.ever) || !list(s.endings)) return null;
      return { unlocked: s.unlocked, lit: s.lit, ever: s.ever, endings: s.endings, crank: !!s.crank, mid: s.mid && typeof s.mid === 'object' && !Array.isArray(s.mid) && JSON.stringify(s.mid).length < 6000 ? s.mid : {} };
    } catch (e) { return null; }
  }
  const restart = s => { if (store.set('faros.save', s)) location.replace(location.pathname + location.search); };

  // ---- install and update ----
  let prompt = null, reg = null, state = '';
  addEventListener('beforeinstallprompt', e => { e.preventDefault(); prompt = e; if (page === 'settings' && !menu.hidden) show(page, true); });
  const standalone = () => matchMedia('(display-mode: standalone), (display-mode: fullscreen)').matches && !document.fullscreenElement || navigator.standalone;
  const fresh = () => { state = 'ready'; gear.classList.add('new'); if (!menu.hidden && page === 'settings') show(page, true); };
  if ('serviceWorker' in navigator && !test) {
    navigator.serviceWorker.register('sw.js').then(r => {
      reg = r;
      const watch = w => w && w.addEventListener('statechange', () => { if (w.state === 'installed' && navigator.serviceWorker.controller) fresh(); });
      if (r.waiting && navigator.serviceWorker.controller) fresh();
      watch(r.installing);
      r.addEventListener('updatefound', () => watch(r.installing));
    }).catch(e => keep(errors, e.message, 10));
  }
  async function check() {
    state = 'checking'; show(page, true);
    try {
      await reg.update();
      const w = reg.installing;
      if (w) await new Promise(done => w.addEventListener('statechange', () => { if (w.state !== 'installing') done(); }));
      state = reg.waiting ? 'ready' : w && w.state === 'redundant' ? 'noupdate' : 'latest';
    } catch (e) { state = 'noupdate'; }
    if (page === 'settings') show(page, true);
  }
  function apply() {
    navigator.serviceWorker.addEventListener('controllerchange', () => location.reload(), { once: true });
    reg.waiting.postMessage('skip');
  }

  // ---- pages ----
  const pages = {
    main: () => [el('h2', { textContent: t('paused') }), btn(t('go'), close), btn(t('how'), () => show('how')), btn(t('settings'), () => show('settings')), btn(t('again'), () => show('again')), btn(t('comments'), () => show('comments')), btn(t('privacy'), () => show('privacy')), p(t('version') + ' ' + VERSION, 'dim')],
    again: () => [el('h2', { textContent: t('again') }), p(t('againText')), btn(t('cancel'), () => show('main')), btn(t('againYes'), () => { close(); farosGame.again(); })],
    how: () => [el('h2', { textContent: t('how') }), el('ul', {}, t('howList').map(x => el('li', { textContent: x })))],
    settings: () => [el('h2', { textContent: t('settings') }),
      choice(t('lang'), lang(), [['el', 'Ελληνικά'], ['en', 'English']], v => save({ lang: v })),
      ['vol', 'music', 'effects'].map(k => el('div', { className: 'row' }, el('span', { textContent: t(k) }), el('input', { type: 'range', min: 0, max: 100, step: 5, value: settings[k], ariaLabel: t(k), oninput: e => save({ [k]: +e.target.value }) }))),
      ['captions', 'edge'].map(k => choice(t(k), settings[k], [[true, t('on')], [false, t('off')]], v => save({ [k]: v }))),
      navigator.vibrate ? choice(t('buzz'), settings.buzz, [[true, t('on')], [false, t('off')]], v => { save({ buzz: v }); if (v) navigator.vibrate(40); }) : p(t('nobuzz'), 'dim'),
      choice(t('size'), settings.size, [[1, t('s1')], [1.18, t('s2')], [1.36, t('s3')]], v => save({ size: v })),
      h(t('progress')), p(t('saved'), 'dim'), el('div', { className: 'row' }, btn(t('exp'), () => show('exp'), ''), btn(t('imp'), () => show('imp'), ''), btn(t('del'), () => show('del'), 'danger')),
      h(t('app')), standalone() ? p(t('installed'), 'dim') : btn(t('install'), async e => {
        if (prompt) { prompt.prompt(); prompt = null; }
        else e.target.after(p(/iPad|iPhone|iPod/.test(navigator.userAgent) ? t('ios') : t('manual')));
      }),
      p(t('offline'), 'dim'),
      state === 'ready' ? [p(t('ready')), btn(t('apply'), apply)] : [reg ? btn(t('update'), check) : btn(t('update'), () => location.reload()), state ? p(t(state), 'dim') : null],
      p(t('version') + ' ' + VERSION, 'dim')],
    exp: () => {
      const said = p('', 'dim'), box = el('textarea', { readOnly: true, rows: 5, value: code() });
      return [el('h2', { textContent: t('exp') }), p(t('expText')), box, btn(t('copy'), () => copy(box.value, said)),
        btn(t('file'), () => el('a', { href: URL.createObjectURL(new Blob([box.value], { type: 'text/plain' })), download: 'faros-proodos.txt' }).click()), said];
    },
    imp: () => {
      const said = p('', 'dim'), box = el('textarea', { rows: 5 });
      const file = el('input', { type: 'file', accept: '.txt,text/plain', hidden: true, onchange: async () => { box.value = (await file.files[0].slice(0, 12000).text()).trim(); } });
      return [el('h2', { textContent: t('imp') }), p(t('impText')), box, file, btn(t('pick'), () => file.click()),
        btn(t('load'), () => { const s = read(box.value); if (s) restart(s); else said.textContent = t('bad'); }), said];
    },
    del: () => [el('h2', { textContent: t('del') }), p(t('delText')), btn(t('cancel'), () => show('settings')), btn(t('delYes'), () => restart(FRESH), 'wide danger')],
    comments: () => {
      const got = store.get('faros.save', {}), list = a => a && a.length ? a.join(', ') : t('none');
      const rest = [`${t('fVersion')}: ${VERSION}`, `${t('fLang')}: ${lang()}`, `${t('fDevice')}: ${navigator.userAgent}`,
        `${t('fScreen')}: ${screen.width}x${screen.height}, ${innerWidth}x${innerHeight} @${devicePixelRatio}`,
        `${t('fProgress')}: ${t('fNight')} ${night}, ${t('fUnlocked')} ${got.unlocked || 1}, ${t('fLit')}: ${list(got.lit)}, ${t('fEndings')}: ${list(got.endings)}`,
        `${t('fErrors')}:\n${errors.join('\n') || t('none')}`, `${t('fMoves')}:\n${moves.join('\n') || t('none')}`].join('\n');
      const report = () => `${t('fComment')}: ${box.value.trim()}\n${rest}`;
      const box = el('textarea', { rows: 5, maxLength: 3000, value: draft, placeholder: t('msg'), ariaLabel: t('msg'), oninput: () => { draft = box.value; } });
      const said = p('', 'dim');
      const go = btn(t('send'), async () => {
        if (!box.value.trim()) return void (said.textContent = t('empty'));
        go.disabled = true;
        try { await send(report()); draft = box.value = ''; said.textContent = t('sent'); }
        catch (e) { said.textContent = t('failed'); }
        go.disabled = false;
      });
      return [el('h2', { textContent: t('comments') }), box, p(t('noname'), 'dim'), p(t('sends')), el('pre', { textContent: rest }),
        formOpen ? go : p(t('closed')), btn(t('copy'), () => copy(report(), said)), said];
    },
    privacy: () => [el('h2', { textContent: t('privacy') }), t('priv').map(x => p(x)), choice(t('stats'), consent() === true, [[true, t('on')], [false, t('off')]], told)]
  };
  function show(name, same) {
    const y = menu.scrollTop;
    page = name; dress();
    sheet.replaceChildren(...[pages[name](), name === 'main' ? [] : btn(t('back'), () => show(['exp', 'imp', 'del'].includes(name) ? 'settings' : 'main'))].flat(3).filter(Boolean));
    menu.scrollTop = same ? y : 0;
  }

  // keys typed in the menu must not reach the game
  for (const type of ['keydown', 'keyup']) menu.addEventListener(type, e => { if (e.key !== 'Escape') e.stopPropagation(); });
  addEventListener('keydown', e => { if (e.key === 'Escape' && !gear.hidden) menu.hidden ? open() : close(); });
  document.addEventListener('visibilitychange', () => { if (document.hidden && !gear.hidden && menu.hidden) open(); });

  dress();   // the loading screen speaks the chosen language too

  window.farosShell = {
    note: what => { const n = /^night (\d)$/.exec(what); if (n) night = +n[1]; keep(moves, what, 80); },
    count,
    word: k => t(k),
    ready: () => { if (!menu.hidden) farosGame.pause(true); },
    started() {
      document.body.append(swap, gear, menu, note);
      gear.hidden = swap.hidden = false;
      dress();
      // asked again on another visit if it was left without an answer, but not for ever
      const times = store.get('faros.asked', 0);
      if (counting() && consent() === null && times < 3) { store.set('faros.asked', times + 1); note.hidden = false; notice(); setTimeout(() => { note.hidden = true; }, 40000); }
      count();
    }
  };
})();
