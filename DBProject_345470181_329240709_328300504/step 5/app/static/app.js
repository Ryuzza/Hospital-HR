// Hospital HR – small helpers for the forms.

// 1. Searchable drop-downs: a filter box above every <select data-search>.
document.querySelectorAll('select[data-search]').forEach(function (sel) {
  if (sel.options.length < 12) return;          // short lists need no filter
  var box = document.createElement('input');
  box.type = 'search';
  box.className = 'search-box';
  box.placeholder = 'Type to filter ' + (sel.options.length - 1).toLocaleString() + ' options…';
  sel.parentNode.insertBefore(box, sel);
  box.addEventListener('input', function () {
    var words = box.value.toLowerCase().split(/\s+/).filter(Boolean);
    var first = null;
    for (var i = 0; i < sel.options.length; i++) {
      var opt = sel.options[i];
      if (!opt.value) continue;
      var text = opt.text.toLowerCase();
      var ok = words.every(function (w) { return text.indexOf(w) >= 0; });
      opt.hidden = !ok;
      if (ok && !first) first = opt;
    }
    var cur = sel.options[sel.selectedIndex];
    if (words.length && first && (!cur || cur.hidden || !cur.value)) {
      sel.value = first.value;
      sel.dispatchEvent(new Event('change'));
    }
  });
});

// 2. Two-step choice (contract: first the employee, then one of their contracts).
document.querySelectorAll('select[data-child]').forEach(function (parent) {
  parent.addEventListener('change', function () {
    var child = document.getElementById(parent.dataset.child);
    child.innerHTML = '<option value="">loading…</option>';
    if (!parent.value) { child.innerHTML = '<option value="">— choose first —</option>'; return; }
    fetch(parent.dataset.api + '?parent=' + encodeURIComponent(parent.value))
      .then(function (r) { return r.json(); })
      .then(function (rows) {
        child.innerHTML = rows.length ? '' : '<option value="">no records</option>';
        rows.forEach(function (row) {
          var o = document.createElement('option');
          o.value = row[0]; o.textContent = row[1];
          child.appendChild(o);
        });
      });
  });
});

// 3. Ask before a test-run is turned into a real run.
document.querySelectorAll('form').forEach(function (form) {
  form.addEventListener('submit', function (ev) {
    var commit = form.querySelector('input[name="mode"][value="commit"]:checked');
    if (commit && !confirm('The changes will be saved in the database. Continue?')) ev.preventDefault();
    var btn = form.querySelector('button[type="submit"]');
    if (btn && !ev.defaultPrevented) { btn.disabled = true; btn.style.opacity = .7; btn.lastChild.textContent = ' Working…'; }
  });
});
