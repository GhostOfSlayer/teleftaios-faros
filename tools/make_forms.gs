// Makes the two Google Forms of the game and prints the text for web_src/config.js.
// Open https://script.google.com , New project, paste all of this, press Run, allow access,
// then copy what appears in the log.
function makeForms() {
  const make = (title, names, long) => {
    const form = FormApp.create(title);
    form.setCollectEmail(false);
    try { form.setPublished(true); } catch (e) {}
    const items = names.map(n => long.includes(n) ? form.addParagraphTextItem().setTitle(n) : form.addTextItem().setTitle(n));
    // a filled-in link shows which "entry" number each question has
    const answer = form.createResponse();
    items.forEach((it, i) => answer.withItemResponse((long.includes(names[i]) ? it.asParagraphTextItem() : it.asTextItem()).createResponse('q_' + names[i])));
    const fields = {};
    answer.toPrefilledUrl().replace(/(entry\.\d+)=q_(\w+)/g, (m, entry, name) => { fields[name] = entry; });
    console.log('Φόρμα «%s»: %s', title, form.getEditUrl());
    return { url: form.getPublishedUrl().replace(/viewform.*$/, 'formResponse'), fields: fields };
  };
  const feedback = make('Τελευταίος Φάρος: σχόλια', ['message', 'version', 'device', 'errors', 'moves'], ['message', 'errors', 'moves']);
  const stats = make('Τελευταίος Φάρος: μέτρηση', ['event', 'version', 'lang', 'device'], []);
  console.log('window.FAROS_CONFIG = ' + JSON.stringify({ feedback: feedback, stats: stats }) + ';');
}
