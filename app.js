:root{
  --bg: #1c1f21;
  --panel: #25292b;
  --paper: #f1ede2;
  --ink: #1c1f21;
  --muted: #9aa3a8;
  --line: #3a4144;
  --amber: #f0b429;
  --amber-deep: #c98a14;
  --crit: #e34f3a;
  --high: #ef8a3c;
  --med: #e8c547;
  --low: #5fa46a;
  --mono: 'Courier New', 'Roboto Mono', monospace;
  --sans: -apple-system, BlinkMacSystemFont, 'Segoe UI', system-ui, sans-serif;
}
*{box-sizing:border-box;}
body{margin:0;background:var(--bg);color:var(--paper);font-family:var(--sans);min-height:100vh;}
.hidden{display:none !important;}

/* ---- Login / Setup screens (shared look) ---- */
#screen-setup, #screen-login{min-height:100vh;display:flex;align-items:center;justify-content:center;padding:20px;}
.login-card{
  background:var(--panel);border:1px solid var(--line);border-radius:12px;
  width:100%;max-width:400px;padding:32px 28px;
  box-shadow:0 20px 60px rgba(0,0,0,.4);border-top:4px solid var(--amber);
}
.login-card .logo{font-size:34px;text-align:center;margin-bottom:6px;}
.login-card h2{text-align:center;margin:0 0 4px;font-size:20px;}
.login-card .sub{text-align:center;color:var(--muted);font-size:13px;margin-bottom:24px;}
.login-card label{display:block;font-size:12px;font-weight:700;color:var(--muted);margin:14px 0 6px;}
.login-card .err{color:var(--crit);font-size:12px;margin-top:8px;line-height:1.5;display:none;}
.login-card .btn{width:100%;margin-top:20px;padding:12px;font-size:15px;}
.login-card .btn[disabled]{opacity:.6;cursor:default;}
.login-note{color:var(--muted);font-size:11px;text-align:center;margin-top:16px;line-height:1.6;}
.login-note code{background:var(--bg);padding:1px 5px;border-radius:3px;font-family:var(--mono);}
.login-note a{color:var(--amber);text-decoration:none;}
.login-note a:hover{text-decoration:underline;}

/* ---- App screen ---- */
#screen-app{max-width:1100px;margin:0 auto;padding:28px 20px 80px;}
.head{
  display:flex;align-items:flex-end;justify-content:space-between;
  border-bottom:3px solid var(--amber);padding-bottom:16px;margin-bottom:22px;flex-wrap:wrap;gap:12px;
}
.head h1{font-size:24px;margin:0 0 4px;letter-spacing:0.5px;}
.head .sub{color:var(--muted);font-size:13px;font-family:var(--mono);}
.head-right{display:flex;align-items:center;gap:14px;flex-wrap:wrap;}
.stamp{
  font-family:var(--mono);font-size:11px;color:var(--bg);background:var(--amber);
  padding:4px 10px;border-radius:2px;transform:rotate(-2deg);font-weight:bold;letter-spacing:1px;
}
.user-chip{display:flex;align-items:center;gap:10px;font-size:13px;color:var(--muted);}
.user-chip .name{color:var(--paper);font-weight:700;}
.user-chip button{
  background:none;border:1px solid var(--line);color:var(--muted);font-size:12px;
  padding:4px 10px;border-radius:14px;cursor:pointer;font-family:var(--sans);
}
.user-chip button:hover{border-color:var(--amber);color:var(--amber);}
.conn-dot{
  width:9px;height:9px;border-radius:50%;background:var(--low);display:inline-block;
  box-shadow:0 0 0 3px rgba(95,164,106,.2);
}
.conn-dot.offline{background:var(--crit);box-shadow:0 0 0 3px rgba(227,79,58,.2);}

.storage-banner{
  background:#3a2f15;color:var(--amber);border:1px solid #6b5420;
  padding:10px 14px;border-radius:6px;font-size:13px;margin-bottom:16px;text-align:center;
}

.toolbar{display:flex;gap:10px;flex-wrap:wrap;margin-bottom:18px;align-items:center;}
.search-box{flex:1;min-width:200px;}
input[type=text], select, textarea{
  width:100%;background:var(--panel);border:1px solid var(--line);color:var(--paper);
  padding:10px 12px;border-radius:6px;font-family:var(--sans);font-size:14px;
}
input[type=text]:focus, select:focus, textarea:focus{outline:none;border-color:var(--amber);}
select{cursor:pointer;}
.btn{
  background:var(--amber);color:var(--ink);border:none;padding:10px 18px;border-radius:6px;
  font-weight:700;cursor:pointer;font-size:14px;font-family:var(--sans);white-space:nowrap;
}
.btn:hover{background:var(--amber-deep);}
.btn.ghost{background:transparent;color:var(--paper);border:1px solid var(--line);font-weight:500;}
.btn.ghost:hover{border-color:var(--amber);color:var(--amber);}
.btn.danger{background:var(--crit);color:#fff;}
.btn.danger:hover{background:#b53a29;}
.filters{display:flex;gap:8px;flex-wrap:wrap;}
.filters select{width:auto;min-width:140px;}
.count{color:var(--muted);font-size:13px;margin-bottom:14px;font-family:var(--mono);min-height:16px;}

.grid{display:grid;gap:10px;}
.card{
  background:var(--panel);border:1px solid var(--line);border-radius:8px;padding:14px 16px;
  display:flex;align-items:center;gap:14px;cursor:pointer;transition:border-color .15s;
  border-inline-end:6px solid var(--low);
}
.card:hover{border-color:var(--amber);}
.card .code{font-family:var(--mono);font-weight:bold;font-size:15px;color:var(--amber);min-width:90px;}
.card .body{flex:1;min-width:0;}
.card .model{font-size:12px;color:var(--muted);font-family:var(--mono);}
.card .desc{font-size:14px;margin-top:2px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;}
.badge{font-size:11px;font-weight:700;padding:3px 9px;border-radius:20px;white-space:nowrap;font-family:var(--mono);}
.badge.crit{background:rgba(227,79,58,.18);color:var(--crit);}
.badge.high{background:rgba(239,138,60,.18);color:var(--high);}
.badge.med{background:rgba(232,197,71,.18);color:var(--med);}
.badge.low{background:rgba(95,164,106,.18);color:var(--low);}

.empty{text-align:center;padding:60px 20px;color:var(--muted);border:1px dashed var(--line);border-radius:10px;}
.empty .big{font-size:40px;margin-bottom:10px;}

/* ---- Modals ---- */
.overlay{
  position:fixed;inset:0;background:rgba(0,0,0,.6);display:none;
  align-items:flex-start;justify-content:center;padding:30px 16px;overflow-y:auto;z-index:50;
}
.overlay.open{display:flex;}
.modal{
  background:var(--paper);color:var(--ink);border-radius:10px;width:100%;max-width:680px;
  padding:26px 26px 22px;box-shadow:0 20px 60px rgba(0,0,0,.5);
}
.modal h2{margin:0 0 18px;font-size:19px;border-bottom:2px solid var(--amber);padding-bottom:10px;}
.modal label{display:block;font-size:12px;font-weight:700;color:#5b5b55;margin:14px 0 5px;}
.modal label .req{color:var(--crit);}
.modal input[type=text], .modal select, .modal textarea{background:#fff;border:1px solid #cfc9b8;color:var(--ink);}
.modal textarea{resize:vertical;min-height:54px;font-family:var(--sans);}
.row2{display:grid;grid-template-columns:1fr 1fr;gap:14px;}
.modal-actions{display:flex;justify-content:space-between;gap:10px;margin-top:22px;padding-top:16px;border-top:1px solid #e0dccb;}
.modal-actions .right{display:flex;gap:8px;}

.detail-field{margin-bottom:14px;}
.detail-field .k{font-size:11px;font-weight:700;color:#5b5b55;margin-bottom:3px;}
.detail-field .v{font-size:14px;line-height:1.5;white-space:pre-wrap;}
.detail-field .v.empty-val{color:#a39d8c;font-style:italic;}

@media (max-width:560px){
  .row2{grid-template-columns:1fr;}
  .card{flex-wrap:wrap;}
}
