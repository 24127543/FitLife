import { api, esc, showMsg, showErr, renderTable, fmtDate } from './common.js';

let current = { id: null, page: 1, q: '' };

function formatRows(rows, columns) {
  return rows.map(r => {
    const out = { ...r };
    for (const c of columns) {
      const v = r[c.key];
      if (v === null || v === undefined) out[c.key] = '—';
      else if (c.type === 'date') out[c.key] = fmtDate(v);
      else if (c.type === 'datetime' && v) out[c.key] = fmtDateTime(v);
      else if (c.type === 'money' && v != null && v !== '') out[c.key] = formatMoney(v);
    }
    return out;
  });
}

function fmtDateTime(v) {
  if (!v) return '';
  const d = new Date(v);
  if (Number.isNaN(d.getTime())) return fmtDate(v);
  return d.toLocaleString('vi-VN');
}
function formatMoney(v) {
  const n = Number(v);
  if (Number.isNaN(n)) return v;
  return n.toLocaleString('vi-VN') + ' đ';
}

export async function loadEntity(id, opts = {}) {
  if (id !== current.id) { current.id = id; current.page = 1; current.q = ''; }
  if (opts.page) current.page = opts.page;
  if (opts.q !== undefined) current.q = opts.q;
  const box = document.getElementById('entityTable');
  const status = document.getElementById('entityStatus');
  const pager = document.getElementById('entityPager');
  const qInput = document.getElementById('entitySearch');
  if (qInput) qInput.value = current.q;
  showMsg(status, 'Đang tải dữ liệu...', 'info');
  box.innerHTML = '';
  pager.innerHTML = '';
  try {
    const params = new URLSearchParams({ page: String(current.page), pageSize: '20' });
    if (current.q) params.set('q', current.q);
    const data = await api(`/api/entities/${encodeURIComponent(id)}?${params.toString()}`);
    const cols = data.entity.columns.map(c => c.key);
    const labels = Object.fromEntries(data.entity.columns.map(c => [c.key, c.label]));
    const rows = formatRows(data.rows, data.entity.columns);
    renderTable(box, rows, {
      columns: cols,
      labels,
      empty: 'Không có dữ liệu phù hợp.',
      rowClass: (r) => {
        const statusVal = (r.TrangThai || r.TinhTrang || r.TrangThaiKy || '').toString();
        if (/Đã kết thúc|Đã chốt|Ngưng|Hết hạn/i.test(statusVal)) return 'muted-row';
        return '';
      }
    });
    const totalPages = Math.max(1, Math.ceil(data.total / data.pageSize));
    status.innerHTML = `<span class="muted">Tổng: <strong>${esc(data.total)}</strong> dòng</span>${data.q ? ` <span class="muted">· Từ khóa: "${esc(data.q)}"</span>` : ''}`;
    pager.innerHTML = `
      <div class="pager">
        <button class="btn ghost" id="entityPrev" ${data.page <= 1 ? 'disabled' : ''}>Trước</button>
        <span class="muted">Trang ${data.page} / ${totalPages}</span>
        <button class="btn ghost" id="entityNext" ${data.page >= totalPages ? 'disabled' : ''}>Sau</button>
      </div>`;
    document.getElementById('entityPrev')?.addEventListener('click', () => { if (current.page > 1) { current.page -= 1; loadEntity(current.id); } });
    document.getElementById('entityNext')?.addEventListener('click', () => { if (current.page < totalPages) { current.page += 1; loadEntity(current.id); } });
  } catch (err) {
    showErr(status, err);
  }
}

export function initEntities() {
  document.getElementById('entitySearchForm')?.addEventListener('submit', (e) => {
    e.preventDefault();
    const q = document.getElementById('entitySearch').value.trim();
    current.page = 1; current.q = q;
    if (current.id) loadEntity(current.id);
  });
  document.getElementById('entityClear')?.addEventListener('click', () => {
    document.getElementById('entitySearch').value = '';
    current.page = 1; current.q = '';
    if (current.id) loadEntity(current.id);
  });
  window.addEventListener('fitlife:refresh', () => { if (current.id && !document.getElementById('view-entity').classList.contains('hidden')) loadEntity(current.id); });
}
