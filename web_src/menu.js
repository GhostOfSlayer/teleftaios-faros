// The menu around the game: pause, how to play, settings, progress, comments, privacy,
// install, offline and update. The game talks to it through window.farosShell.
(() => {
  const VERSION = window.FAROS_VERSION, CFG = window.FAROS_CONFIG || {};
  const test = location.hash.startsWith('#test');
  const store = {
    get(k, d) { try { const v = JSON.parse(localStorage.getItem(k)); return v ?? d; } catch (e) { return d; } },
    set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); return true; } catch (e) { return false; } }
  };
  const settings = Object.assign({ lang: null, vol: 100, buzz: true, size: 1, stats: true }, store.get('faros.settings', {}));
  const lang = () => store.get('faros.settings', {}).lang || settings.lang || 'el';

  // ---- what happened lately, for comments ----
  const moves = [], errors = [], t0 = Date.now();
  const keep = (list, what, n) => { list.push(Math.round((Date.now() - t0) / 1000) + 's ' + String(what).slice(0, 200)); if (list.length > n) list.shift(); };
  addEventListener('error', e => keep(errors, e.message + ' ' + (e.filename || '').split('/').pop() + ':' + e.lineno, 8));
  addEventListener('unhandledrejection', e => keep(errors, e.reason && e.reason.message || e.reason, 8));
  const consoleError = console.error.bind(console);
  console.error = (...a) => { keep(errors, a.join(' '), 8); consoleError(...a); };

  const device = () => `${navigator.userAgent} | ${innerWidth}x${innerHeight}@${devicePixelRatio} | ${lang()}`;
  const kind = () => matchMedia('(pointer:coarse)').matches ? 'mobile' : 'desktop';
  const post = (to, values) => {
    const body = new URLSearchParams();
    for (const [name, v] of Object.entries(values)) body.append(to.fields[name], v);
    return fetch(to.url, { method: 'POST', mode: 'no-cors', body });
  };

  // ---- anonymous counting: no name, no cookie, no identifier ----
  const counting = !test && CFG.stats && CFG.stats.url && !/^(localhost|127\.)/.test(location.hostname);
  let asked = store.get('faros.told', false), waiting = [];
  const count = event => {
    if (!counting || store.get('faros.settings', {}).stats === false) return;
    if (!asked) return void waiting.push(event);
    post(CFG.stats, { event, version: VERSION, lang: lang(), device: kind() }).catch(() => {});
  };
  const told = yes => {
    if (asked) return;
    asked = true; store.set('faros.told', true); save({ stats: yes });
    note.hidden = true; waiting.splice(0).forEach(count);
  };

  // ---- words ----
  const W = {
    el: { menu: 'Μενού', paused: 'Παύση', go: 'Συνέχεια', how: 'Πώς παίζεται', settings: 'Ρυθμίσεις', comments: 'Στείλε σχόλιο', privacy: 'Απόρρητο', back: 'Πίσω',
      lang: 'Γλώσσα', vol: 'Ένταση ήχου', buzz: 'Δόνηση', on: 'Ναι', off: 'Όχι', nobuzz: 'Αυτή η συσκευή δεν υποστηρίζει δόνηση.', size: 'Γράμματα', s1: 'Κανονικά', s2: 'Μεγάλα', s3: 'Πολύ μεγάλα',
      progress: 'Πρόοδος', saved: 'Αποθηκεύεται μόνη της στο τέλος κάθε νύχτας, σε αυτή τη συσκευή.', exp: 'Εξαγωγή', imp: 'Εισαγωγή', del: 'Διαγραφή',
      expText: 'Κράτησε αυτόν τον κωδικό. Με αυτόν συνεχίζεις σε άλλη συσκευή.', copy: 'Αντιγραφή', copied: 'Αντιγράφηκε.', nocopy: 'Δεν αντιγράφηκε. Διάλεξέ το με το χέρι.', file: 'Αποθήκευση σε αρχείο',
      impText: 'Επικόλλησε τον κωδικό ή διάλεξε το αρχείο. Η τωρινή πρόοδος θα αντικατασταθεί.', pick: 'Διάλεξε αρχείο', load: 'Φόρτωσέ το', bad: 'Αυτό δεν είναι κωδικός του παιχνιδιού.',
      delText: 'Να σβηστεί όλη η πρόοδος; Νύχτες, τέλη και αναμμένα μέρη. Δεν γίνεται αναίρεση.', delYes: 'Ναι, διάγραψέ τη', cancel: 'Άκυρο',
      app: 'Εφαρμογή', install: 'Εγκατάσταση στο κινητό', installed: 'Το παιχνίδι είναι εγκατεστημένο.', ios: 'Σε iPhone: πάτα το κουμπί κοινοποίησης στο Safari και μετά «Προσθήκη στην οθόνη Αφετηρίας».', manual: 'Άνοιξε το μενού του browser και διάλεξε «Εγκατάσταση» ή «Προσθήκη στην αρχική οθόνη».', offline: 'Μετά το πρώτο άνοιγμα παίζει και χωρίς internet.',
      update: 'Έλεγχος για νέα έκδοση', checking: 'Ψάχνω…', latest: 'Έχεις την τελευταία έκδοση.', ready: 'Υπάρχει νέα έκδοση. Η νύχτα που παίζεις θα ξαναρχίσει.', apply: 'Ενημέρωση τώρα', noupdate: 'Δεν μπόρεσα να ελέγξω. Δοκίμασε όταν έχεις internet.', version: 'Έκδοση',
      howList: ['Πάτα κάπου για να περπατήσεις εκεί.', 'Οι χρυσοί κύκλοι δείχνουν ό,τι μπορείς να αγγίξεις.', 'Στο σχοινί του φάρου, σύρε αριστερά ή δεξιά για να στρέψεις το φως.', 'Ό,τι φωτίζεις γίνεται όπως ήταν παλιά. Ό,τι μένει στο σκοτάδι είναι ερείπιο.', 'Κάθε βάζο λάδι ανάβει ένα μόνο μέρος. Διάλεξε με ησυχία.', 'Με υπολογιστή: κλικ, σύρσιμο ή βελάκια. Esc για παύση.'],
      msg: 'Τι σου άρεσε, τι σε μπέρδεψε, τι χάλασε;', sends: 'Μαζί με το σχόλιο στέλνονται αυτά και τίποτα άλλο:', send: 'Αποστολή', sent: 'Στάλθηκε. Ευχαριστώ!', failed: 'Δεν στάλθηκε. Έχεις internet;', empty: 'Γράψε πρώτα κάτι.', closed: 'Η αποστολή δεν έχει ανοίξει ακόμα. Μπορείς να τα αντιγράψεις και να τα στείλεις όπως θέλεις.', copyAll: 'Αντιγραφή όλων', noname: 'Μην γράψεις στοιχεία σου αν δεν θέλεις να τα δούμε.',
      fVersion: 'Έκδοση', fDevice: 'Συσκευή', fErrors: 'Λάθη', fMoves: 'Τελευταίες κινήσεις', none: '(κανένα)',
      priv: ['Η πρόοδος και οι ρυθμίσεις μένουν μόνο στη συσκευή σου.', 'Δεν υπάρχουν cookies, διαφημίσεις ή λογαριασμοί.', 'Ανώνυμη μέτρηση: όταν ανοίγει το παιχνίδι ή αρχίζει και τελειώνει μια νύχτα, στέλνεται το γεγονός, η έκδοση, η γλώσσα και αν είναι κινητό ή υπολογιστής. Όχι όνομα ούτε αναγνωριστικό.', 'Σχόλια στέλνονται μόνο όταν πατήσεις «Αποστολή», και βλέπεις πριν τι περιέχουν.', 'Και τα δύο πηγαίνουν σε Google Forms του δημιουργού. Η Google, όπως κάθε server, βλέπει τη διεύθυνση IP σου.'],
      stats: 'Ανώνυμη μέτρηση', told: 'Μετράμε ανώνυμα πόσοι παίζουν. Χωρίς όνομα και cookies.', ok: 'Εντάξει', no: 'Όχι', more: 'Δες το «Απόρρητο» στο μενού.' },
    en: { menu: 'Menu', paused: 'Paused', go: 'Continue', how: 'How to play', settings: 'Settings', comments: 'Send a comment', privacy: 'Privacy', back: 'Back',
      lang: 'Language', vol: 'Volume', buzz: 'Vibration', on: 'On', off: 'Off', nobuzz: 'This device does not support vibration.', size: 'Text', s1: 'Normal', s2: 'Large', s3: 'Very large',
      progress: 'Progress', saved: 'Saved by itself at the end of every night, on this device.', exp: 'Export', imp: 'Import', del: 'Erase',
      expText: 'Keep this code. With it you can continue on another device.', copy: 'Copy', copied: 'Copied.', nocopy: 'Not copied. Select it by hand.', file: 'Save as a file',
      impText: 'Paste the code or choose the file. Your present progress will be replaced.', pick: 'Choose a file', load: 'Load it', bad: 'That is not a code from this game.',
      delText: 'Erase all progress? Nights, endings and places you lit. This cannot be undone.', delYes: 'Yes, erase it', cancel: 'Cancel',
      app: 'App', install: 'Install on this phone', installed: 'The game is installed.', ios: 'On iPhone: tap the share button in Safari, then “Add to Home Screen”.', manual: 'Open the browser menu and choose “Install” or “Add to home screen”.', offline: 'After the first visit it also plays without internet.',
      update: 'Check for a new version', checking: 'Looking…', latest: 'You have the latest version.', ready: 'A new version is ready. The night you are playing will start again.', apply: 'Update now', noupdate: 'Could not check. Try again with internet.', version: 'Version',
      howList: ['Tap somewhere to walk there.', 'Gold rings show what you can touch.', 'At a lighthouse rope, drag left or right to turn the light.', 'What you light becomes as it once was. What stays dark is a ruin.', 'Each jar of oil lights one place only. Take your time choosing.', 'On a computer: click, drag or arrow keys. Esc pauses.'],
      msg: 'What did you like, what confused you, what broke?', sends: 'This is sent with your comment, and nothing else:', send: 'Send', sent: 'Sent. Thank you!', failed: 'Not sent. Are you online?', empty: 'Write something first.', closed: 'Sending is not open yet. You can copy everything and send it however you like.', copyAll: 'Copy all', noname: 'Do not write personal details unless you want us to see them.',
      fVersion: 'Version', fDevice: 'Device', fErrors: 'Errors', fMoves: 'Last moves', none: '(none)',
      priv: ['Progress and settings stay only on your device.', 'No cookies, ads or accounts.', 'Anonymous counting: when the game opens, or a night starts or ends, the event, the version, the language and whether it is a phone or a computer are sent. No name and no identifier.', 'Comments are sent only when you press “Send”, and you see first what they contain.', 'Both go to the maker’s Google Forms. Google, like any server, sees your IP address.'],
      stats: 'Anonymous counting', told: 'We count players anonymously. No name, no cookies.', ok: 'Fine', no: 'No', more: 'See “Privacy” in the menu.' }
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
  let page = 'main', draft = '';
  sheet.setAttribute('role', 'dialog');

  function dress() {
    gear.setAttribute('aria-label', t('menu'));
    menu.style.setProperty('--k', settings.size);
    document.documentElement.lang = lang();
    if (!note.hidden) notice();
  }
  function notice() {
    note.replaceChildren(el('span', { textContent: t('told') + ' ' + t('more') }), el('div', {}, btn(t('ok'), () => told(true), ''), btn(t('no'), () => told(false), '')));
  }
  function open(at = 'main') { menu.hidden = false; if (window.farosGame) farosGame.pause(true); show(at); }
  function close() { menu.hidden = true; document.activeElement.blur(); if (window.farosGame) farosGame.pause(false); document.getElementById('canvas').focus(); }

  // ---- progress ----
  const FRESH = { unlocked: 1, lit: [], ever: [], endings: [], crank: false };
  const code = () => btoa(JSON.stringify({ game: 'faros', save: store.get('faros.save', FRESH) }));
  function read(text) {
    try {
      const d = JSON.parse(atob(text.trim())), s = d.save, list = a => Array.isArray(a) && a.every(x => typeof x === 'string' && x.length < 30) && a.length < 50;
      if (d.game !== 'faros' || !Number.isInteger(s.unlocked) || s.unlocked < 1 || s.unlocked > 4 || !list(s.lit) || !list(s.ever) || !list(s.endings)) return null;
      return { unlocked: s.unlocked, lit: s.lit, ever: s.ever, endings: s.endings, crank: !!s.crank };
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
    }).catch(e => keep(errors, e.message, 8));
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
    main: () => [el('h2', { textContent: t('paused') }), btn(t('go'), close), btn(t('how'), () => show('how')), btn(t('settings'), () => show('settings')), btn(t('comments'), () => show('comments')), btn(t('privacy'), () => show('privacy')), p(t('version') + ' ' + VERSION, 'dim')],
    how: () => [el('h2', { textContent: t('how') }), el('ul', {}, t('howList').map(x => el('li', { textContent: x })))],
    settings: () => [el('h2', { textContent: t('settings') }),
      choice(t('lang'), lang(), [['el', 'Ελληνικά'], ['en', 'English']], v => save({ lang: v })),
      el('div', { className: 'row' }, el('span', { textContent: t('vol') }), el('input', { type: 'range', min: 0, max: 100, step: 5, value: settings.vol, ariaLabel: t('vol'), oninput: e => save({ vol: +e.target.value }) })),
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
      const file = el('input', { type: 'file', accept: '.txt,text/plain', hidden: true, onchange: async () => { box.value = (await file.files[0].slice(0, 5000).text()).trim(); } });
      return [el('h2', { textContent: t('imp') }), p(t('impText')), box, file, btn(t('pick'), () => file.click()),
        btn(t('load'), () => { const s = read(box.value); if (s) restart(s); else said.textContent = t('bad'); }), said];
    },
    del: () => [el('h2', { textContent: t('del') }), p(t('delText')), btn(t('cancel'), () => show('settings')), btn(t('delYes'), () => restart(FRESH), 'wide danger')],
    comments: () => {
      const data = { version: VERSION, device: device(), errors: errors.join('\n') || t('none'), moves: moves.join('\n') || t('none') };
      const all = () => `${box.value}\n\n${t('fVersion')}: ${data.version}\n${t('fDevice')}: ${data.device}\n${t('fErrors')}:\n${data.errors}\n${t('fMoves')}:\n${data.moves}`;
      const box = el('textarea', { rows: 5, maxLength: 3000, value: draft, placeholder: t('msg'), ariaLabel: t('msg'), oninput: () => { draft = box.value; } });
      const said = p('', 'dim'), open_ = CFG.feedback && CFG.feedback.url;
      const send = btn(t('send'), async () => {
        if (!box.value.trim()) return void (said.textContent = t('empty'));
        send.disabled = true;
        try { await post(CFG.feedback, { message: box.value, ...data }); draft = box.value = ''; said.textContent = t('sent'); }
        catch (e) { said.textContent = t('failed'); }
        send.disabled = false;
      });
      return [el('h2', { textContent: t('comments') }), box, p(t('noname'), 'dim'), p(t('sends')), el('pre', { textContent: all().slice(box.value.length).trim() }),
        open_ ? send : p(t('closed')), btn(t('copyAll'), () => copy(all(), said)), said];
    },
    privacy: () => [el('h2', { textContent: t('privacy') }), t('priv').map(x => p(x)), choice(t('stats'), settings.stats, [[true, t('on')], [false, t('off')]], v => { told(v); save({ stats: v }); })]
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

  window.farosShell = {
    note: what => keep(moves, what, 40),
    count,
    ready: () => { if (!menu.hidden) farosGame.pause(true); },
    started() {
      document.body.append(gear, menu, note);
      settings.lang = settings.lang || null;
      gear.hidden = false;
      dress();
      if (counting && !asked) { note.hidden = false; notice(); setTimeout(() => told(true), 25000); }
      if (!store.get('faros.seen', false)) { store.set('faros.seen', true); count('new player'); }
      count('open');
    }
  };
})();
