import { api, esc, showMsg, showErr, setBusy, renderTable, formDataObj, fmtDate } from './common.js';

/**
 * M1/V5 (Tài) - nguồn runtime chính.
 * DM-09: Tra cứu CN công tác tại ngày D (fn_XacDinhChiNhanhTaiNgay)
 * DM-10: Điều chuyển nhân viên (sp_DieuChuyenNhanVien)
 * DM-11: Tính hoa hồng PT theo kỳ (sp_TinhHoaHongPT)
 * DM-12: Xóa kết quả hoa hồng kỳ chưa chốt (DELETE dbo.HoaHongPT)
 * DM-13: Chốt kỳ hoa hồng (sp_ChotKyHoaHong)
 * KT-06: Đối soát baseline/optimized (hỗ trợ, không phải DM riêng)
 * Phụ trợ M1/V5: demo trigger TRG_MucHoaHongPT_AppendOnly (không thuộc DM-09..13)
 */
export function initModule1() {
function kyFromForm() {
  return { thang: Number(document.getElementById('kyThang').value), nam: Number(document.getElementById('kyNam').value) };
}

async function loadMetaM1() {
  try {
    const data = await api('/api/meta');
    renderTable(document.getElementById('rateTable'), data.mucHoaHong, {
      labels: { NgayApDung: 'Ngày áp dụng', SoTien: 'Số tiền/buổi' },
      empty: 'Chưa có mức hoa hồng.',
    });
    if (data.mucHoaHong?.[0]?.NgayApDung) {
      document.getElementById('rateTestDate').value = String(data.mucHoaHong[0].NgayApDung).slice(0, 10);
    }
  } catch (err) {
    showErr(document.getElementById('rateTable'), err);
  }
}

// DM-09: Tra cứu chi nhánh công tác tại ngày D (KB-08/V5, KT-06)
async function runLookup(maNV, ngay) {
  const el = document.getElementById('lookupResult');
  showMsg(el, 'Đang tra cứu...');
  try {
    const data = await api(`/api/m1/lich-su-cong-tac?maNV=${encodeURIComponent(maNV)}&ngay=${encodeURIComponent(ngay)}`);
    const maCN = data.maCNTaiNgay === null
      ? '<span class="muted">NULL (không có bản công tác chứa ngày này)</span>'
      : `<strong class="hl-inline">CN ${esc(data.maCNTaiNgay)}</strong>`;
    let html = `<div class="msg ok">MaNV <strong>${esc(data.maNV)}</strong> tại ngày <strong>${esc(data.ngay)}</strong> → MaCN công tác: ${maCN} <span class="muted">(fn_XacDinhChiNhanhTaiNgay)</span></div>`;
    html += `<div class="subhead">Lịch sử công tác</div>`;
    el.innerHTML = html;
    const tableDiv = document.createElement('div');
    el.appendChild(tableDiv);
    renderTable(tableDiv, data.lichSu, {
      labels: { MaNV: 'MaNV', HoTen: 'Họ tên', MaCN: 'MaCN', TenCN: 'Tên CN', NgayBatDau: 'Ngày bắt đầu', NgayKetThuc: 'Ngày kết thúc', TinhTrang: 'Tình trạng' },
      rowClass: (r) => {
        const d = String(data.ngay);
        const start = String(r.NgayBatDau).slice(0, 10);
        const end = r.NgayKetThuc ? String(r.NgayKetThuc).slice(0, 10) : '9999-12-31';
        return (d >= start && d <= end) ? 'hl' : '';
      },
      empty: 'NV này chưa có lịch sử công tác.',
    });
    return data;
  } catch (err) {
    showErr(el, err);
  }
}
async function handleLookup(e) {
  e.preventDefault();
  const { maNV, ngay } = formDataObj(e.target);
  await runLookup(maNV, ngay);
}

// DM-10: Điều chuyển nhân viên (KB-08/V5, KT-06)
async function handleTransfer(e) {
  e.preventDefault();
  const el = document.getElementById('transferResult');
  const btn = e.submitter;
  setBusy(btn, true, 'Đang chạy...');
  showMsg(el, 'Đang thực hiện điều chuyển (sp_DieuChuyenNhanVien)...');
  const body = formDataObj(e.target);
  try {
    const data = await api('/api/m1/dieu-chuyen', { method: 'POST', body: JSON.stringify(body) });
    let html = `<div class="msg ok">${esc(data.message)}</div><div class="subhead">5 bản ghi công tác gần nhất sau điều chuyển</div>`;
    el.innerHTML = html;
    const tableDiv = document.createElement('div');
    el.appendChild(tableDiv);
    renderTable(tableDiv, data.lichSuSau, {
      labels: { MaNV: 'MaNV', MaCN: 'MaCN', NgayBatDau: 'Ngày bắt đầu', NgayKetThuc: 'Ngày kết thúc' },
      rowClass: (r) => r.NgayKetThuc === null ? 'good' : '',
    });
  } catch (err) {
    showErr(el, err);
  } finally {
    setBusy(btn, false);
  }
}

// Phụ trợ M1/V5: quản lý mức hoa hồng + minh họa TRG_MucHoaHongPT_AppendOnly (không thuộc DM-09..13)
async function handleAddRate(e) {
  e.preventDefault();
  const el = document.getElementById('rateResult');
  showMsg(el, 'Đang thêm mức hoa hồng...');
  try {
    const data = await api('/api/m1/muc-hoa-hong', { method: 'POST', body: JSON.stringify(formDataObj(e.target)) });
    showMsg(el, data.message, 'ok');
    await loadMetaM1();
  } catch (err) { showErr(el, err); }
}
async function handleRateUpdate() {
  const el = document.getElementById('rateResult');
  showMsg(el, 'Đang thử UPDATE (kỳ vọng bị TRG_MucHoaHongPT_AppendOnly chặn)...');
  try {
    const data = await api('/api/m1/muc-hoa-hong/demo-update', {
      method: 'POST',
      body: JSON.stringify({ ngayApDung: document.getElementById('rateTestDate').value, soTienMoi: document.getElementById('rateTestMoney').value })
    });
    showMsg(el, data.message, 'ok');
  } catch (err) { showErr(el, err); }
}
async function handleRateDelete() {
  const el = document.getElementById('rateResult');
  showMsg(el, 'Đang thử DELETE (kỳ vọng bị TRG_MucHoaHongPT_AppendOnly chặn)...');
  try {
    const data = await api('/api/m1/muc-hoa-hong/demo-delete', {
      method: 'POST',
      body: JSON.stringify({ ngayApDung: document.getElementById('rateTestDate').value })
    });
    showMsg(el, data.message, 'ok');
  } catch (err) { showErr(el, err); }
}

// Hoa hồng theo kỳ
// DM-11: Tính hoa hồng PT theo kỳ
async function handleTinhKy() {
  const el = document.getElementById('kyResult');
  const { thang, nam } = kyFromForm();
  const btn = document.getElementById('btnTinh');
  setBusy(btn, true);
  showMsg(el, `Đang tính hoa hồng kỳ ${thang}/${nam} (DM-11, sp_TinhHoaHongPT)...`);
  try {
    const data = await api('/api/m1/tinh-hoa-hong', { method: 'POST', body: JSON.stringify({ thang, nam }) });
    showMsg(el, data.message, 'ok');
    await handleXemKy();
  } catch (err) { showErr(el, err); }
  finally { setBusy(btn, false); }
}

async function handleXemKy() {
  const el = document.getElementById('kyResult');
  const summaryEl = document.getElementById('kySummary');
  const tableEl = document.getElementById('kyTable');
  const { thang, nam } = kyFromForm();
  showMsg(el, `Đang tải hoa hồng kỳ ${thang}/${nam}...`);
  try {
    const data = await api(`/api/m1/hoa-hong?thang=${thang}&nam=${nam}`);
    const ky = data.ky;
    if (!ky) {
      showMsg(el, `Không tìm thấy kỳ ${thang}/${nam} trong KyHoaHong.`, 'err');
      summaryEl.innerHTML = ''; tableEl.innerHTML = '';
      return null;
    }
    const badge = ky.TrangThai === 'Đã chốt' ? '<span class="badge err">Đã chốt</span>' : '<span class="badge ok">Chưa chốt</span>';
    el.innerHTML = `<div class="msg ok">Kỳ <strong>${esc(ky.Thang)}/${esc(ky.Nam)}</strong> — Trạng thái: ${badge} — Ngày áp dụng mức: <code>${esc(String(ky.NgayApDung).slice(0,10))}</code></div>`;
    const statKy = document.getElementById('statKy'); if (statKy) statKy.textContent = ky.TrangThai;
    const statKySub = document.getElementById('statKySub'); if (statKySub) statKySub.textContent = `Kỳ ${ky.Thang}/${ky.Nam}`;
    const s = data.summary || {};
    summaryEl.innerHTML = `<div class="kv">
      <div class="k">Số dòng HoaHongPT</div><div><strong>${esc(s.SoDong ?? 0)}</strong></div>
      <div class="k">Tổng số buổi</div><div><strong>${esc(Number(s.TongSoBuoi||0).toLocaleString('vi-VN'))}</strong></div>
      <div class="k">Tổng tiền hoa hồng</div><div><strong>${esc(Number(s.TongTien||0).toLocaleString('vi-VN'))}</strong></div>
    </div>`;
    renderTable(tableEl, data.rows, {
      labels: { MaNV: 'MaHLV', HoTen: 'Họ tên', MaCN: 'MaCN', TenCN: 'Tên CN', Thang: 'Tháng', Nam: 'Năm', SoBuoi: 'Số buổi', SoTienMotBuoi: 'Số tiền/buổi', TongHoaHong: 'Tổng hoa hồng' },
      rowClass: (r) => Number(r.MaNV) === 1 ? 'hl' : '',
      empty: 'Chưa có dữ liệu hoa hồng cho kỳ này. Bấm "Tính hoa hồng" để tạo dữ liệu.',
    });
    return data;
  } catch (err) {
    showErr(el, err); summaryEl.innerHTML = ''; tableEl.innerHTML = '';
  }
}

// DM-13: Chốt kỳ hoa hồng
async function handleChotKy() {
  const el = document.getElementById('kyResult');
  const { thang, nam } = kyFromForm();
  if (!confirm(`Chốt kỳ ${thang}/${nam}? (DM-13) Kỳ đã chốt sẽ bị TRG_KyHoaHong_KhoaKyChot khóa (không sửa/xóa/tính lại).`)) return;
  showMsg(el, `Đang chốt kỳ ${thang}/${nam} (DM-13, sp_ChotKyHoaHong)...`);
  try {
    const data = await api('/api/m1/chot-ky', { method: 'POST', body: JSON.stringify({ thang, nam }) });
    showMsg(el, data.message, 'ok');
    await handleXemKy();
  } catch (err) { showErr(el, err); }
}

// DM-12: Xóa kết quả hoa hồng kỳ chưa chốt
async function handleXoaKy() {
  const el = document.getElementById('kyResult');
  const { thang, nam } = kyFromForm();
  if (!confirm(`Xóa HoaHongPT của kỳ ${thang}/${nam}? (DM-12) Chỉ thành công khi kỳ CHƯA chốt.`)) return;
  showMsg(el, `Đang xóa HoaHongPT kỳ ${thang}/${nam} (DM-12)...`);
  try {
    const data = await api(`/api/m1/hoa-hong?thang=${thang}&nam=${nam}`, { method: 'DELETE' });
    showMsg(el, data.message, 'ok');
    await handleXemKy();
  } catch (err) { showErr(el, err); }
}

// Đối soát
function buildSqlText(mode, table, tu, den) {
  if (mode === 'baseline') {
    return `-- Baseline (sai RB-21): gán theo lh.MaCN\nSELECT lh.MaHLV, lh.MaCN, COUNT(*) AS SoBuoi\nFROM dbo.${table} AS lh\nWHERE lh.TrangThai = N'Đã hoàn thành'\n  AND lh.ThoiGianBatDau >= '${tu}'\n  AND lh.ThoiGianBatDau <  '${den}'\nGROUP BY lh.MaHLV, lh.MaCN\nORDER BY lh.MaHLV, lh.MaCN;`;
  }
  return `-- Sau tối ưu (đúng RB-21): CN tại ngày dạy\nSELECT lh.MaHLV,\n       dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE)) AS MaCN,\n       COUNT(*) AS SoBuoi\nFROM dbo.${table} AS lh\nWHERE lh.TrangThai = N'Đã hoàn thành'\n  AND lh.ThoiGianBatDau >= '${tu}'\n  AND lh.ThoiGianBatDau <  '${den}'\nGROUP BY lh.MaHLV,\n         dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE))\nORDER BY lh.MaHLV, MaCN;`;
}

async function runKT06(tu, den, thang, nam) {
  const el = document.getElementById('kt06Result');
  const baseEl = document.getElementById('kt06Baseline');
  const optEl = document.getElementById('kt06Optimized');
  const cmpEl = document.getElementById('kt06Compare');
  const btn = document.getElementById('btnRunKT06');
  setBusy(btn, true, 'Đang chạy...');
  showMsg(el, 'Đang chạy KT-06 (baseline + tối ưu + đối soát HoaHongPT)...');
  baseEl.innerHTML = ''; optEl.innerHTML = ''; cmpEl.innerHTML = '';
  try {
    const data = await api(`/api/m1/kt06/compare?tu=${encodeURIComponent(tu)}&den=${encodeURIComponent(den)}&thang=${encodeURIComponent(thang)}&nam=${encodeURIComponent(nam)}`);
    const c = data.compare;
    document.getElementById('sqlBaseline').textContent = buildSqlText('baseline', data.bookingTable, tu, den);
    document.getElementById('sqlOptimized').textContent = buildSqlText('optimized', data.bookingTable, tu, den);

    const hlv1Base = c.hlv1.baseline.map(x => `CN ${x.MaCN} (${x.SoBuoi} buổi)`).join(', ') || 'không có';
    const hlv1Opt = c.hlv1.optimized.map(x => `CN ${x.MaCN} (${x.SoBuoi} buổi)`).join(', ') || 'không có';
    const ok = c.soDongLech === 0;
    const sameAsBad = c.baselineVsOptimized.onlyInA.length === 0 && c.baselineVsOptimized.onlyInB.length === 0;
    el.innerHTML = `<div class="msg ${ok ? 'ok' : 'err'}">
      <strong>Kết luận:</strong> HLV 1 đổi CN 1→2 từ <code>2026-07-01</code> nên các buổi tháng 6/2026 phải thuộc <strong>CN 1</strong>.<br/>
      Baseline (lấy <code>lh.MaCN</code>) gán: <strong>${esc(hlv1Base)}</strong> ${sameAsBad ? '' : '→ <span class="bad-text">SAI RB-21</span>'}.<br/>
      Sau tối ưu (hàm tại ngày dạy) gán: <strong>${esc(hlv1Opt)}</strong> → <span class="good-text">ĐÚNG</span>.<br/>
      SoDongLech (tối ưu vs HoaHongPT kỳ ${esc(thang)}/${esc(nam)}) = <strong>${esc(c.soDongLech)}</strong> ${ok ? '✓' : '✗'}.
      <span class="muted">(Bảng nguồn: ${esc(data.bookingTable)}, ${esc(data.baseline.rowCount)} dòng)</span>
    </div>`;
    const statRows = document.getElementById('statRows'); if (statRows) statRows.textContent = data.optimized.rowCount;
    const statRowsSub = document.getElementById('statRowsSub'); if (statRowsSub) statRowsSub.textContent = `Kỳ ${thang}/${nam} · SoDongLech ${c.soDongLech}`;
    const b1 = document.getElementById('statHLV1Base'); if (b1) b1.textContent = hlv1Base || '-';
    const o1 = document.getElementById('statHLV1Opt'); if (o1) o1.textContent = hlv1Opt || '-';

    renderTable(baseEl, data.baseline.rows, {
      labels: { MaHLV: 'MaHLV', MaCN: 'MaCN (lịch hẹn)', SoBuoi: 'Số buổi' },
      rowClass: (r) => Number(r.MaHLV) === 1 ? 'hl-bad' : '',
      empty: 'Không có dòng.'
    });
    renderTable(optEl, data.optimized.rows, {
      labels: { MaHLV: 'MaHLV', MaCN: 'MaCN (tại ngày dạy)', SoBuoi: 'Số buổi' },
      rowClass: (r) => Number(r.MaHLV) === 1 ? 'good' : '',
      empty: 'Không có dòng.'
    });

    const rows = [
      { muc: 'Baseline rows', giaTri: data.baseline.rowCount },
      { muc: 'Optimized rows', giaTri: data.optimized.rowCount },
      { muc: 'HoaHongPT rows (kỳ)', giaTri: data.hoaHong.rowCount },
      { muc: 'SoDongLech (optimized vs HoaHongPT)', giaTri: c.soDongLech },
      { muc: 'Baseline khác Optimized (chỉ ở baseline)', giaTri: c.baselineVsOptimized.onlyInA.join('; ') || '(không)' },
      { muc: 'Baseline khác Optimized (chỉ ở optimized)', giaTri: c.baselineVsOptimized.onlyInB.join('; ') || '(không)' },
      { muc: 'Logical reads (baseline, 3 lần)', giaTri: '590 / 590 / 590' },
      { muc: 'Logical reads (optimized, 3 lần)', giaTri: '17 / 17 / 17 (~35x ít hơn)' },
    ];
    renderTable(cmpEl, rows, { labels: { muc: 'Mục', giaTri: 'Giá trị' } });
  } catch (err) {
    showErr(el, err);
  } finally {
    setBusy(btn, false);
  }
}

async function handleKT06(e) {
  e.preventDefault();
  const p = formDataObj(e.target);
  await runKT06(p.tu, p.den, p.thang, p.nam);
}

// Modal for plan images
function openModal(src, caption) {
  const modal = document.getElementById('imgModal');
  document.getElementById('modalImg').src = src;
  document.getElementById('modalCaption').textContent = caption || '';
  modal.classList.add('open');
  modal.setAttribute('aria-hidden', 'false');
}
function closeModal() {
  const modal = document.getElementById('imgModal');
  modal.classList.remove('open');
  modal.setAttribute('aria-hidden', 'true');
  document.getElementById('modalImg').src = '';
}

function wire() {
  document.getElementById('btnRefreshMeta')?.addEventListener('click', () => { /* health handled by shell */ loadMetaM1(); });
  document.getElementById('formLookup')?.addEventListener('submit', handleLookup);
  document.getElementById('formTransfer')?.addEventListener('submit', handleTransfer);
  document.getElementById('formAddRate')?.addEventListener('submit', handleAddRate);
  document.getElementById('btnRateUpdate')?.addEventListener('click', handleRateUpdate);
  document.getElementById('btnRateDelete')?.addEventListener('click', handleRateDelete);
  document.getElementById('btnTinh')?.addEventListener('click', handleTinhKy);
  document.getElementById('btnXemKy')?.addEventListener('click', handleXemKy);
  document.getElementById('btnChot')?.addEventListener('click', handleChotKy);
  document.getElementById('btnXoaKy')?.addEventListener('click', handleXoaKy);
  document.getElementById('formKT06')?.addEventListener('submit', handleKT06);

  // presets
  document.getElementById('presetLookupBefore')?.addEventListener('click', () => {
    document.getElementById('lookupMaNV').value = 1; document.getElementById('lookupNgay').value = '2026-06-15';
    runLookup(1, '2026-06-15');
  });
  document.getElementById('presetLookupAfter')?.addEventListener('click', () => {
    document.getElementById('lookupMaNV').value = 1; document.getElementById('lookupNgay').value = '2026-07-15';
    runLookup(1, '2026-07-15');
  });
  document.getElementById('presetTransferValid')?.addEventListener('click', () => {
    document.getElementById('transferMaNV').value = 2; document.getElementById('transferMaCNMoi').value = 2; document.getElementById('transferNgay').value = '2026-08-01';
    showMsg(document.getElementById('transferResult'), 'Đã nạp preset hợp lệ (NV 2 → CN 2, 2026-08-01). Bấm "Điều chuyển" để chạy. Lưu ý: nếu đã chạy trước đó thì SP có thể báo trạng thái hiện tại.', 'info');
  });
  document.getElementById('presetTransferInvalid')?.addEventListener('click', () => {
    document.getElementById('transferMaNV').value = 1; document.getElementById('transferMaCNMoi').value = 2; document.getElementById('transferNgay').value = '2026-08-01';
    showMsg(document.getElementById('transferResult'), 'Đã nạp preset lỗi (NV 1 đang ở CN 2). Bấm "Điều chuyển" để thấy lỗi RB từ SP.', 'info');
  });
  document.getElementById('btnPresetKT06')?.addEventListener('click', () => {
    const f = document.getElementById('formKT06');
    f.tu.value = '2026-06-01'; f.den.value = '2026-07-01'; f.thang.value = 6; f.nam.value = 2026;
    runKT06('2026-06-01', '2026-07-01', 6, 2026);
  });

  // scenario buttons
  document.querySelectorAll('[data-action]').forEach(btn => {
    btn.addEventListener('click', async () => {
      const a = btn.dataset.action;
      if (a === 'health') { window.dispatchEvent(new CustomEvent('fitlife:refresh')); window.scrollTo({top:0,behavior:'smooth'}); }
      if (a === 'lookup-before') { location.hash = '#/tab/tra-cuu'; setTimeout(()=>document.getElementById('presetLookupBefore')?.click(), 50); }
      if (a === 'lookup-after') { location.hash = '#/tab/tra-cuu'; setTimeout(()=>document.getElementById('presetLookupAfter')?.click(), 50); }
      if (a === 'kt06') { location.hash = '#/tab/doi-soat'; setTimeout(()=>document.getElementById('btnPresetKT06')?.click(), 50); }
      if (a === 'view-ky') { location.hash = '#/tab/hoa-hong-ky'; setTimeout(async ()=>{ document.getElementById('kyThang').value = 6; document.getElementById('kyNam').value = 2026; await handleXemKy(); }, 60); }
      if (a === 'rate-block') { location.hash = '#/tab/muc-hoa-hong'; setTimeout(()=>handleRateUpdate(), 60); }
      if (a === 'delete-ky') { location.hash = '#/tab/hoa-hong-ky'; setTimeout(async ()=>{ document.getElementById('kyThang').value = 6; document.getElementById('kyNam').value = 2026; await handleXoaKy(); }, 60); }
      if (a === 'lock-ky') { location.hash = '#/tab/hoa-hong-ky'; setTimeout(async ()=>{ document.getElementById('kyThang').value = 6; document.getElementById('kyNam').value = 2026; await handleChotKy(); }, 60); }
    });
  });

  // image modal
  function captionFor(src) {
    if (src.includes('baseline')) return 'Actual Execution Plan — Baseline KT-06 (Clustered Index Scan, logical reads 590).';
    if (src.includes('optim')) return 'Actual Execution Plan — Sau tối ưu KT-06 (filtered index + LichSuCongTac, logical reads 17).';
    return src;
  }
  document.querySelectorAll('.zoomable').forEach(img => {
    img.addEventListener('click', () => openModal(img.dataset.plan || img.src, captionFor(img.src)));
  });
  const btnOpenPlan = document.getElementById('btnOpenPlan');
  if (btnOpenPlan) btnOpenPlan.addEventListener('click', (e) => { openModal(e.currentTarget.dataset.plan, captionFor(e.currentTarget.dataset.plan)); });
  document.getElementById('modalClose')?.addEventListener('click', closeModal);
  document.getElementById('imgModal')?.addEventListener('click', (e) => { if (e.target.id === 'imgModal') closeModal(); });
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') closeModal(); });
}

  const TAB_GROUP = {
    'tra-cuu': 'nhan-su',
    'dieu-chuyen': 'nhan-su',
    'muc-hoa-hong': 'nhan-su',
    'hoa-hong-ky': 'nhan-su',
    'doi-soat': 'nhan-su',
    'm2-dang-ky-mua-goi': 'hoi-vien',
    'm2-ghi-diem-xet-hang': 'hoi-vien',
    'm2-kiem-tra-cong': 'hoi-vien',
    'm3-checkin-out': 'checkin-pt',
    'm3-dat-lich-pt': 'checkin-pt',
    'm3-huy-doi-lich': 'checkin-pt',
    'm3-hoan-thanh-danh-gia': 'checkin-pt',
    'm4-lap-hoa-don': 'hoa-don-bao-cao',
    'm4-bao-cao-doanh-thu': 'hoa-don-bao-cao',
    'm4-bao-cao-lap-day': 'hoa-don-bao-cao',
  };

  function showGroup(group) {
    const g = group || 'nhan-su';
    document.querySelectorAll('[data-home-group]').forEach(btn => {
      const active = btn.dataset.homeGroup === g;
      btn.classList.toggle('active', active);
      btn.setAttribute('aria-selected', active ? 'true' : 'false');
    });
    document.querySelectorAll('[data-home-group-panel]').forEach(p => p.classList.toggle('hidden', p.dataset.homeGroupPanel !== g));
  }

  function showTab(tab) {
    const key = TAB_GROUP[tab] ? tab : 'tra-cuu';
    const group = TAB_GROUP[key] || 'nhan-su';
    showGroup(group);

    // active state only for cards in visible group
    document.querySelectorAll('[data-home-tab]').forEach(btn => {
      const active = btn.dataset.homeTab === key;
      btn.classList.toggle('active', active);
      btn.setAttribute('aria-pressed', active ? 'true' : 'false');
    });
    document.querySelectorAll('[data-tab-panel]').forEach(p => p.classList.toggle('hidden', p.dataset.tabPanel !== key));

    // M1 lazy loads only
    if (key === 'doi-soat' && !showTab._kt06) { showTab._kt06 = true; runKT06('2026-06-01','2026-07-01',6,2026); }
    if (key === 'hoa-hong-ky' && !showTab._ky) { showTab._ky = true; handleXemKy(); }
    if (key === 'tra-cuu' && !showTab._lookup) { showTab._lookup = true; runLookup(1,'2026-06-15'); }
  }

  wire();
  loadMetaM1();

  // group tabs
  document.querySelectorAll('[data-home-group]').forEach(btn => btn.addEventListener('click', () => {
    const group = btn.dataset.homeGroup;
    const first = document.querySelector(`[data-home-group-panel="${group}"] [data-home-tab]`);
    const tab = first?.dataset.homeTab || 'tra-cuu';
    const next = `#/tab/${tab}`;
    if (location.hash === next) showTab(tab);
    else location.hash = next;
  }));

  document.querySelectorAll('[data-home-tab]').forEach(btn => btn.addEventListener('click', () => {
    const next = `#/tab/${btn.dataset.homeTab}`;
    if (location.hash === next) showTab(btn.dataset.homeTab);
    else location.hash = next;
  }));
  window.addEventListener('fitlife:home', (e) => showTab(e.detail?.tab || 'tra-cuu'));
  window.addEventListener('fitlife:refresh', () => loadMetaM1());
  // initial route handled by shell -> fitlife:home
}
