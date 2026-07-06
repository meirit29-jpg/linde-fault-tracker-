/* =========================================================
   מאגר תקלות מלגזות לינדה — לוגיקת אפליקציה
   שמירה: Supabase (מאגר משותף בין כל המכשירים, עם עדכון חי)
   פרטי חיבור + כניסה: נשמרים מקומית (localStorage), לזיהוי בלבד
   ========================================================= */
(function () {
  'use strict';

  var CREDS_KEY = 'linde-faults:supabase-creds';
  var PROFILE_KEY = 'linde-faults:user-profile';
  var LOCAL_RECORDS_KEY = 'linde-faults:records'; // fallback only

  var records = [];       // active (non-deleted) records currently shown
  var trashRecords = [];  // soft-deleted records
  var editingId = null;
  var db = null;
  var showingTrash = false;

  function $(id) { return document.getElementById(id); }

  function escapeHtml(str) {
    if (str === undefined || str === null) return '';
    return String(str).replace(/[&<>"']/g, function (m) {
      return ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[m];
    });
  }

  function sevClass(s) {
    if (s === 'קריטי') return 'crit';
    if (s === 'גבוה') return 'high';
    if (s === 'נמוך') return 'low';
    return 'med';
  }
  function sevBarColor(s) {
    if (s === 'קריטי') return 'var(--crit)';
    if (s === 'גבוה') return 'var(--high)';
    if (s === 'נמוך') return 'var(--low)';
    return 'var(--med)';
  }
  function uid() { return 'r' + Date.now() + Math.random().toString(36).slice(2, 7); }
  function isValidPhone(v) {
    var digits = v.replace(/\D/g, '');
    return digits.length >= 9 && digits.length <= 10;
  }
  function normKey(model, code) {
    return (model || '').trim().toLowerCase() + '|' + (code || '').trim().toLowerCase();
  }

  /* ---------- local helper storage (creds + profile + fallback records) ---------- */
  var hasLocalStorage = (function () {
    try {
      window.localStorage.setItem('__test__', '1');
      window.localStorage.removeItem('__test__');
      return true;
    } catch (e) { return false; }
  })();
  var memoryStore = {};

  function localGet(key) {
    try {
      if (hasLocalStorage) {
        var v = window.localStorage.getItem(key);
        return v !== null ? JSON.parse(v) : null;
      }
      return Object.prototype.hasOwnProperty.call(memoryStore, key) ? memoryStore[key] : null;
    } catch (e) { return null; }
  }
  function localSet(key, value) {
    try {
      if (hasLocalStorage) window.localStorage.setItem(key, JSON.stringify(value));
      else memoryStore[key] = value;
    } catch (e) { /* ignore */ }
  }
  function localDelete(key) {
    try {
      if (hasLocalStorage) window.localStorage.removeItem(key);
      else delete memoryStore[key];
    } catch (e) { /* ignore */ }
  }

  /* ============================================================
     SCREEN 0 — SUPABASE CONNECTION SETUP
     ============================================================ */
  function initConnection() {
    var creds = localGet(CREDS_KEY);
    if (creds && creds.url && creds.key) {
      testAndConnect(creds.url, creds.key, true);
    } else {
      showSetup();
    }
  }

  function showSetup(prefillUrl, prefillKey, errMsg) {
    $('screen-setup').classList.remove('hidden');
    $('screen-login').classList.add('hidden');
    $('screen-app').classList.add('hidden');
    if (prefillUrl) $('setup_url').value = prefillUrl;
    if (prefillKey) $('setup_key').value = prefillKey;
    var errEl = $('setupErr');
    if (errMsg) {
      errEl.textContent = errMsg;
      errEl.style.display = 'block';
    } else {
      errEl.style.display = 'none';
    }
  }

  function testAndConnect(url, key, silentIfFail) {
    var btn = $('setupSubmitBtn');
    var originalLabel = btn.textContent;
    btn.disabled = true;
    btn.textContent = 'בודק חיבור...';

    var client;
    try {
      client = window.supabase.createClient(url, key);
    } catch (e) {
      btn.disabled = false;
      btn.textContent = originalLabel;
      showSetup(url, key, 'ה-URL אינו תקין. ודאו שהעתקתם את כתובת ה-Project URL המלאה.');
      return;
    }

    client.from('faults').select('id', { count: 'exact', head: true }).then(function (res) {
      btn.disabled = false;
      btn.textContent = originalLabel;

      if (res.error) {
        var msg = describeConnectionError(res.error);
        showSetup(url, key, msg);
        return;
      }

      // Success — save creds and proceed
      db = client;
      localSet(CREDS_KEY, { url: url, key: key });
      $('screen-setup').classList.add('hidden');
      proceedToAuth();
    }).catch(function () {
      btn.disabled = false;
      btn.textContent = originalLabel;
      showSetup(url, key, 'לא ניתן להתחבר. בדקו את חיבור האינטרנט ואת כתובת ה-URL.');
    });
  }

  function describeConnectionError(error) {
    var msg = (error && error.message) || '';
    if (/relation .*faults.* does not exist/i.test(msg)) {
      return 'החיבור לפרויקט תקין, אבל הטבלה "faults" לא קיימת עדיין. הריצו את הקובץ sql/schema.sql ב-SQL Editor של Supabase, ואז נסו שוב.';
    }
    if (/invalid api key/i.test(msg) || /JWT/i.test(msg)) {
      return 'מפתח ה-API אינו תקין. ודאו שהעתקתם את מפתח ה-anon public המלא, ללא רווחים מיותרים.';
    }
    if (/fetch/i.test(msg) || msg === '') {
      return 'לא ניתן להגיע לכתובת שהוזנה. ודאו שה-Project URL נכון ושיש חיבור אינטרנט.';
    }
    return 'שגיאת חיבור: ' + msg;
  }

  $('setupForm').addEventListener('submit', function (e) {
    e.preventDefault();
    var url = $('setup_url').value.trim();
    var key = $('setup_key').value.trim();
    if (!url || !key) {
      showSetup(url, key, 'נא למלא גם את ה-URL וגם את המפתח.');
      return;
    }
    testAndConnect(url, key, false);
  });

  $('backToSetupLink').addEventListener('click', function (e) {
    e.preventDefault();
    var creds = localGet(CREDS_KEY) || {};
    showSetup(creds.url || '', creds.key || '');
  });

  /* ============================================================
     SCREEN 1 — LOGIN (name + phone, local identification only)
     ============================================================ */
  function proceedToAuth() {
    var profile = localGet(PROFILE_KEY);
    if (profile && profile.name && profile.phone) {
      showApp(profile);
    } else {
      showLogin();
    }
  }

  function showLogin() {
    $('screen-login').classList.remove('hidden');
    $('screen-app').classList.add('hidden');
    $('screen-setup').classList.add('hidden');
  }

  function showApp(profile) {
    $('screen-login').classList.add('hidden');
    $('screen-setup').classList.add('hidden');
    $('screen-app').classList.remove('hidden');
    $('userNameLabel').textContent = profile.name;
    loadRecords();
    subscribeToRealtimeUpdates();
  }

  $('loginForm').addEventListener('submit', function (e) {
    e.preventDefault();
    var name = $('login_name').value.trim();
    var phone = $('login_phone').value.trim();
    var errEl = $('loginErr');

    if (!name || !isValidPhone(phone)) {
      errEl.style.display = 'block';
      return;
    }
    errEl.style.display = 'none';

    var profile = { name: name, phone: phone };
    localSet(PROFILE_KEY, profile);
    showApp(profile);
  });

  $('logoutBtn').addEventListener('click', function () {
    if (!confirm('להתנתק ולחזור למסך הכניסה?')) return;
    localDelete(PROFILE_KEY);
    $('loginForm').reset();
    showLogin();
  });

  /* ============================================================
     SCREEN 2 — DATA (Supabase, with duplicate prevention + soft delete)
     ============================================================ */
  function dbToApp(row) {
    return {
      id: row.id,
      model: row.model || '',
      code: row.code || '',
      controller: row.controller || '',
      severity: row.severity || 'בינוני',
      description: row.description || '',
      cause: row.cause || '',
      testOrder: row.test_order || '',
      lindeSolution: row.linde_solution || '',
      fieldExp: row.field_exp || '',
      related: row.related || '',
      notes: row.notes || '',
      deletedAt: row.deleted_at || null
    };
  }
  function appToDb(item) {
    return {
      model: item.model,
      code: item.code,
      controller: item.controller,
      severity: item.severity,
      description: item.description,
      cause: item.cause,
      test_order: item.testOrder,
      linde_solution: item.lindeSolution,
      field_exp: item.fieldExp,
      related: item.related,
      notes: item.notes
    };
  }

  function setConnDot(online) {
    var dot = $('connDot');
    if (!dot) return;
    dot.classList.toggle('offline', !online);
    dot.title = online ? 'מחובר למסד הנתונים המשותף' : 'בעיית חיבור למסד הנתונים';
  }

  function loadRecords() {
    if (db) {
      db.from('faults').select('*').is('deleted_at', null).order('model', { ascending: true }).then(function (res) {
        if (res.error) {
          console.error(res.error);
          setConnDot(false);
          records = localGet(LOCAL_RECORDS_KEY) || [];
        } else {
          setConnDot(true);
          records = res.data.map(dbToApp);
          localSet(LOCAL_RECORDS_KEY, records); // local cache as a safety net
        }
        renderFilters();
        renderGrid();
      });
    } else {
      records = localGet(LOCAL_RECORDS_KEY) || [];
      renderFilters();
      renderGrid();
    }
  }

  function loadTrash() {
    if (!db) { trashRecords = []; renderGrid(); return; }
    db.from('faults').select('*').not('deleted_at', 'is', null)
      .order('deleted_at', { ascending: false }).then(function (res) {
        trashRecords = res.error ? [] : res.data.map(dbToApp);
        renderGrid();
      });
  }

  function subscribeToRealtimeUpdates() {
    if (!db) return;
    db.channel('faults-changes')
      .on('postgres_changes', { event: '*', schema: 'public', table: 'faults' }, function () {
        if (showingTrash) loadTrash(); else loadRecords();
      })
      .subscribe();
  }

  /* ---------- duplicate check ---------- */
  function findDuplicate(model, code, excludeId) {
    var key = normKey(model, code);
    return records.filter(function (r) {
      return r.id !== excludeId && normKey(r.model, r.code) === key;
    })[0] || null;
  }

  function insertRecordRemote(item) {
    if (db) {
      return db.from('faults').insert([appToDb(item)]).select();
    }
    item.id = uid();
    records.push(item);
    localSet(LOCAL_RECORDS_KEY, records);
    return Promise.resolve({ error: null, data: [item] });
  }

  function updateRecordRemote(id, item) {
    if (db) {
      return db.from('faults').update(appToDb(item)).eq('id', id);
    }
    var idx = -1;
    records.forEach(function (r, i) { if (r.id === id) idx = i; });
    if (idx > -1) { item.id = id; records[idx] = item; }
    localSet(LOCAL_RECORDS_KEY, records);
    return Promise.resolve({ error: null });
  }

  /* Soft delete: mark deleted_at instead of removing the row */
  function softDeleteRemote(id) {
    if (db) {
      return db.from('faults').update({ deleted_at: new Date().toISOString() }).eq('id', id);
    }
    records = records.filter(function (r) { return r.id !== id; });
    localSet(LOCAL_RECORDS_KEY, records);
    return Promise.resolve({ error: null });
  }
  function restoreRemote(id) {
    if (db) {
      return db.from('faults').update({ deleted_at: null }).eq('id', id);
    }
    return Promise.resolve({ error: null });
  }
  function hardDeleteRemote(id) {
    if (db) {
      return db.from('faults').delete().eq('id', id);
    }
    return Promise.resolve({ error: null });
  }

  /* ---------- filtering / rendering ---------- */
  function renderFilters() {
    var modelSel = $('filterModel');
    var ctrlSel = $('filterController');
    var curModel = modelSel.value, curCtrl = ctrlSel.value;

    var models = uniqueSorted(records.map(function (r) { return r.model; }));
    var ctrls = uniqueSorted(records.map(function (r) { return r.controller; }));

    modelSel.innerHTML = '<option value="">כל הדגמים</option>' +
      models.map(function (m) { return '<option value="' + escapeHtml(m) + '">' + escapeHtml(m) + '</option>'; }).join('');
    ctrlSel.innerHTML = '<option value="">כל הבקרים</option>' +
      ctrls.map(function (c) { return '<option value="' + escapeHtml(c) + '">' + escapeHtml(c) + '</option>'; }).join('');
    modelSel.value = curModel; ctrlSel.value = curCtrl;
  }

  function uniqueSorted(arr) {
    var seen = {};
    var out = [];
    arr.forEach(function (v) {
      if (v && !seen[v]) { seen[v] = true; out.push(v); }
    });
    out.sort();
    return out;
  }

  function getFiltered() {
    var source = showingTrash ? trashRecords : records;
    var q = $('searchInput').value.trim().toLowerCase();
    var fModel = $('filterModel').value;
    var fCtrl = $('filterController').value;
    var fSev = $('filterSeverity').value;

    return source.filter(function (r) {
      if (fModel && r.model !== fModel) return false;
      if (fCtrl && r.controller !== fCtrl) return false;
      if (fSev && r.severity !== fSev) return false;
      if (q) {
        var hay = [r.model, r.code, r.controller, r.description, r.cause, r.lindeSolution, r.fieldExp, r.notes].join(' ').toLowerCase();
        if (hay.indexOf(q) === -1) return false;
      }
      return true;
    });
  }

  function renderGrid() {
    var grid = $('cardGrid');
    var empty = $('emptyState');
    var list = getFiltered();
    var total = showingTrash ? trashRecords.length : records.length;

    var label = showingTrash
      ? (total === 0 ? '' : 'סל מיחזור: ' + list.length + ' מתוך ' + total)
      : (total === 0 ? '' : 'מציג ' + list.length + ' מתוך ' + total + ' תקלות');
    $('countLabel').textContent = label;

    if (total === 0) {
      grid.innerHTML = '';
      empty.classList.remove('hidden');
      empty.querySelector('div:last-child').textContent = showingTrash
        ? 'סל המיחזור ריק.'
        : 'עדיין אין תקלות במאגר. לחצו על "הוספת תקלה" כדי להתחיל.';
      return;
    }
    empty.classList.add('hidden');

    if (list.length === 0) {
      grid.innerHTML = '<div class="empty">לא נמצאו תוצאות התואמות לחיפוש / סינון.</div>';
      return;
    }

    var sorted = list.slice().sort(function (a, b) {
      return (a.model || '').localeCompare(b.model || '') || (a.code || '').localeCompare(b.code || '');
    });

    grid.innerHTML = sorted.map(function (r) {
      var trashActions = showingTrash
        ? '<div style="display:flex;gap:6px;">'
          + '<button type="button" class="btn ghost restore-btn" data-id="' + r.id + '" style="padding:4px 10px;font-size:12px;">שחזור</button>'
          + '<button type="button" class="btn danger perm-delete-btn" data-id="' + r.id + '" style="padding:4px 10px;font-size:12px;">מחיקה לצמיתות</button>'
          + '</div>'
        : '';
      return '<div class="card" style="border-inline-end-color:' + sevBarColor(r.severity) + '" data-id="' + r.id + '">'
        + '<div class="code">' + (escapeHtml(r.code) || '—') + '</div>'
        + '<div class="body">'
        + '<div class="model">' + (escapeHtml(r.model) || 'דגם לא ידוע') + (r.controller ? ' · ' + escapeHtml(r.controller) : '') + '</div>'
        + '<div class="desc">' + (escapeHtml(r.description) || 'אין תיאור') + '</div>'
        + '</div>'
        + trashActions
        + '<div class="badge ' + sevClass(r.severity) + '">' + (escapeHtml(r.severity) || 'בינוני') + '</div>'
        + '</div>';
    }).join('');

    if (showingTrash) {
      Array.prototype.forEach.call(grid.querySelectorAll('.restore-btn'), function (btn) {
        btn.addEventListener('click', function (e) {
          e.stopPropagation();
          var id = btn.getAttribute('data-id');
          restoreRemote(id).then(function () {
            loadTrash();
            loadRecords();
          });
        });
      });
      Array.prototype.forEach.call(grid.querySelectorAll('.perm-delete-btn'), function (btn) {
        btn.addEventListener('click', function (e) {
          e.stopPropagation();
          var id = btn.getAttribute('data-id');
          if (!confirm('למחוק את התקלה הזו לצמיתות? לא ניתן יהיה לשחזר אותה יותר.')) return;
          hardDeleteRemote(id).then(function () { loadTrash(); });
        });
      });
    } else {
      Array.prototype.forEach.call(grid.querySelectorAll('.card'), function (card) {
        card.addEventListener('click', function () { openDetail(card.getAttribute('data-id')); });
      });
    }
  }

  /* ---------- DETAIL VIEW ---------- */
  function openDetail(id) {
    var r = records.filter(function (x) { return x.id === id; })[0];
    if (!r) return;
    var modal = $('detailModal');

    function field(label, val) {
      return '<div class="detail-field">'
        + '<div class="k">' + label + '</div>'
        + '<div class="v ' + (val ? '' : 'empty-val') + '">' + (val ? escapeHtml(val) : 'לא צוין') + '</div>'
        + '</div>';
    }

    modal.innerHTML =
      '<h2>' + escapeHtml(r.code) + ' — ' + escapeHtml(r.model) + '</h2>'
      + '<div class="row2">' + field('בקר', r.controller) + field('רמת חומרה', r.severity) + '</div>'
      + field('תיאור התקלה', r.description)
      + field('גורם אפשרי', r.cause)
      + field('סדר בדיקות', r.testOrder)
      + field('פתרון לפי לינדה', r.lindeSolution)
      + field('ניסיון מהשטח', r.fieldExp)
      + field('תקלות קשורות', r.related)
      + field('הערות', r.notes)
      + '<div class="modal-actions">'
      + '<button type="button" class="btn danger" id="detailDeleteBtn">מחיקה</button>'
      + '<div class="right">'
      + '<button type="button" class="btn ghost" id="detailCloseBtn">סגירה</button>'
      + '<button type="button" class="btn" id="detailEditBtn">עריכה</button>'
      + '</div>'
      + '</div>';

    $('detailOverlay').classList.add('open');
    $('detailCloseBtn').addEventListener('click', closeDetail);
    $('detailEditBtn').addEventListener('click', function () { closeDetail(); openForm(id); });
    $('detailDeleteBtn').addEventListener('click', function () { deleteRecord(id, true); });
  }
  function closeDetail() { $('detailOverlay').classList.remove('open'); }

  /* ---------- ADD/EDIT FORM ---------- */
  function openForm(id) {
    editingId = id || null;
    var form = $('faultForm');
    form.reset();
    $('deleteBtn').classList.toggle('hidden', !id);
    $('formTitle').textContent = id ? 'עריכת תקלה' : 'הוספת תקלה חדשה';

    if (id) {
      var r = records.filter(function (x) { return x.id === id; })[0];
      $('f_model').value = r.model || '';
      $('f_code').value = r.code || '';
      $('f_controller').value = r.controller || '';
      $('f_severity').value = r.severity || 'בינוני';
      $('f_description').value = r.description || '';
      $('f_cause').value = r.cause || '';
      $('f_testorder').value = r.testOrder || '';
      $('f_lindesolution').value = r.lindeSolution || '';
      $('f_fieldexp').value = r.fieldExp || '';
      $('f_related').value = r.related || '';
      $('f_notes').value = r.notes || '';
    } else {
      $('f_severity').value = 'בינוני';
    }
    $('formOverlay').classList.add('open');
  }
  function closeForm() {
    $('formOverlay').classList.remove('open');
    editingId = null;
  }

  $('addBtn').addEventListener('click', function () { openForm(null); });
  $('cancelBtn').addEventListener('click', closeForm);
  $('formOverlay').addEventListener('click', function (e) { if (e.target.id === 'formOverlay') closeForm(); });
  $('detailOverlay').addEventListener('click', function (e) { if (e.target.id === 'detailOverlay') closeDetail(); });

  $('faultForm').addEventListener('submit', function (e) {
    e.preventDefault();
    var data = {
      id: editingId || undefined,
      model: $('f_model').value.trim(),
      code: $('f_code').value.trim(),
      controller: $('f_controller').value.trim(),
      severity: $('f_severity').value,
      description: $('f_description').value.trim(),
      cause: $('f_cause').value.trim(),
      testOrder: $('f_testorder').value.trim(),
      lindeSolution: $('f_lindesolution').value.trim(),
      fieldExp: $('f_fieldexp').value.trim(),
      related: $('f_related').value.trim(),
      notes: $('f_notes').value.trim()
    };

    var dup = findDuplicate(data.model, data.code, editingId);
    if (dup) {
      var goEdit = confirm(
        'כבר קיימת תקלה עם דגם "' + data.model + '" וקוד "' + data.code + '".\n' +
        'לא ניתן ליצור כפילות.\n\n' +
        'לחצו אישור כדי לפתוח את התקלה הקיימת לעריכה, או ביטול כדי לחזור ולשנות את הפרטים.'
      );
      if (goEdit) {
        closeForm();
        openForm(dup.id);
      }
      return;
    }

    var op = editingId ? updateRecordRemote(editingId, data) : insertRecordRemote(data);
    op.then(function (res) {
      if (res && res.error) {
        if (res.error.code === '23505') {
          alert('תקלה עם אותו דגם וקוד כבר קיימת (זוהתה על ידי השרת). רעננו ונסו שוב.');
        } else {
          alert('שגיאה בשמירה לשרת. נסו שוב.');
          console.error(res.error);
        }
        return;
      }
      closeForm();
      loadRecords();
    });
  });

  $('deleteBtn').addEventListener('click', function () {
    if (editingId) deleteRecord(editingId, false);
  });

  function deleteRecord(id, fromDetail) {
    if (!confirm('להעביר את התקלה לסל המיחזור? ניתן יהיה לשחזר אותה משם בכל עת.')) return;
    softDeleteRemote(id).then(function (res) {
      if (res && res.error) {
        alert('שגיאה במחיקה. נסו שוב.');
        console.error(res.error);
        return;
      }
      if (fromDetail) closeDetail();
      closeForm();
      loadRecords();
    });
  }

  ['searchInput', 'filterModel', 'filterController', 'filterSeverity'].forEach(function (id) {
    $(id).addEventListener('input', renderGrid);
    $(id).addEventListener('change', renderGrid);
  });

  $('clearFilters').addEventListener('click', function () {
    $('searchInput').value = '';
    $('filterModel').value = '';
    $('filterController').value = '';
    $('filterSeverity').value = '';
    renderGrid();
  });

  /* ---------- TRASH TOGGLE ---------- */
  var trashBtn = document.createElement('button');
  trashBtn.type = 'button';
  trashBtn.className = 'btn ghost';
  trashBtn.id = 'trashToggleBtn';
  trashBtn.textContent = '🗑 סל מיחזור';
  (function attachTrashBtn() {
    var toolbar = document.querySelector('#screen-app .toolbar');
    if (toolbar && !document.getElementById('trashToggleBtn')) toolbar.appendChild(trashBtn);
  })();

  trashBtn.addEventListener('click', function () {
    showingTrash = !showingTrash;
    trashBtn.textContent = showingTrash ? '← חזרה לתקלות' : '🗑 סל מיחזור';
    $('addBtn').classList.toggle('hidden', showingTrash);
    if (showingTrash) loadTrash(); else loadRecords();
  });

  /* ---------- EXPORT / IMPORT ---------- */
  $('exportBtn').addEventListener('click', function () {
    var blob = new Blob([JSON.stringify(records, null, 2)], { type: 'application/json' });
    var url = URL.createObjectURL(blob);
    var a = document.createElement('a');
    var stamp = new Date().toISOString().slice(0, 10);
    a.href = url;
    a.download = 'linde-faults-' + stamp + '.json';
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
  });

  $('importBtn').addEventListener('click', function () {
    $('importFile').click();
  });

  $('importFile').addEventListener('change', function (e) {
    var file = e.target.files[0];
    if (!file) return;
    var reader = new FileReader();
    reader.onload = function (ev) {
      try {
        var imported = JSON.parse(ev.target.result);
        if (!Array.isArray(imported)) throw new Error('not an array');
        var valid = imported.filter(function (item) { return item && item.model && item.code; });

        var chain = Promise.resolve();
        var added = 0, skipped = 0;
        valid.forEach(function (item) {
          chain = chain.then(function () {
            if (findDuplicate(item.model, item.code, null)) {
              skipped++;
              return;
            }
            var clean = {
              model: item.model,
              code: item.code,
              controller: item.controller || '',
              severity: item.severity || 'בינוני',
              description: item.description || '',
              cause: item.cause || '',
              testOrder: item.testOrder || '',
              lindeSolution: item.lindeSolution || '',
              fieldExp: item.fieldExp || '',
              related: item.related || '',
              notes: item.notes || ''
            };
            return insertRecordRemote(clean).then(function (res) {
              if (!res.error) {
                added++;
                records.push(clean);
              } else {
                skipped++;
              }
            });
          });
        });

        chain.then(function () {
          loadRecords();
          alert('יובאו ' + added + ' תקלות בהצלחה.' + (skipped > 0 ? ' (' + skipped + ' דולגו כי כבר קיימות)' : ''));
        });
      } catch (err) {
        alert('קובץ לא תקין. יש לייבא קובץ JSON שיוצא מהמערכת הזו.');
      }
      $('importFile').value = '';
    };
    reader.readAsText(file);
  });

  initConnection();
})();
