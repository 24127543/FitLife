export async function api(url, options = {}) {
  const res = await fetch(url, {
    headers: { 'Content-Type': 'application/json', ...(options.headers || {}) },
    ...options,
  });
  const data = await res.json().catch(() => ({ ok: false, error: `HTTP ${res.status}` }));
  if (!res.ok || data.ok === false) {
    const err = new Error(data.error || `HTTP ${res.status}`);
    err.data = data;
    throw err;
  }
  return data;
}

export function esc(v) {
  return String(v ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}
export function showMsg(el, message, type = 'info') { el.innerHTML = `<div class="msg ${type}">${esc(message)}</div>`; }
export function showErr(el, err) { showMsg(el, err?.data?.error || err?.message || String(err), 'err'); }
export function setBusy(btn, busy, label) {
  if (!btn) return;
  if (!btn.dataset.label) btn.dataset.label = btn.textContent;
  btn.disabled = busy;
  btn.textContent = busy ? (label || 'Đang chạy...') : btn.dataset.label;
}
export function formatCell(v, isCode = false) {
  if (v === null || v === undefined) return '<span class="muted">NULL</span>';
  if (typeof v === 'string' && /^\d{4}-\d{2}-\d{2}T/.test(v)) return esc(v.replace('T', ' ').replace(/\.\d+Z?$/, '').replace('Z', ''));
  if (typeof v === 'number') return esc(isCode ? String(v) : v.toLocaleString('vi-VN'));
  return esc(v);
}
function isCodeColumn(col) {
  return /^(Ma[A-Z]|STT$)/.test(col);
}
export function renderTable(el, rows, opts = {}) {
  if (!rows || rows.length === 0) { showMsg(el, opts.empty || 'Không có dữ liệu.', 'info'); return; }
  const cols = opts.columns || Object.keys(rows[0]);
  const thead = cols.map(c => `<th>${esc(opts.labels?.[c] || c)}</th>`).join('');
  const tbody = rows.map(r => {
    const cls = opts.rowClass ? opts.rowClass(r) : '';
    return `<tr class="${cls}">${cols.map(c => `<td>${formatCell(r[c], isCodeColumn(c))}</td>`).join('')}</tr>`;
  }).join('');
  el.innerHTML = `<div class="table-wrap"><table class="table"><thead><tr>${thead}</tr></thead><tbody>${tbody}</tbody></table></div>`;
}
export function formDataObj(form) {
  const fd = new FormData(form); const o = {};
  for (const [k, v] of fd.entries()) o[k] = v;
  return o;
}
export function fmtDate(v) {
  if (!v) return '';
  const s = String(v).slice(0, 10);
  const m = s.match(/^(\d{4})-(\d{2})-(\d{2})$/);
  return m ? `${m[3]}/${m[2]}/${m[1]}` : s;
}
