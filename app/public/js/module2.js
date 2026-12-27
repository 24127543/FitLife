import { api, showMsg, showErr, setBusy, renderTable, formDataObj } from './common.js';

/**
 * M2 (Thiên - Hội viên & Loyalty)
 * DM-01 (KB-01, KT-02): Đăng ký hội viên và mua gói đầu tiên -> POST /api/m2/dang-ky-mua-goi
 * DM-03 (KB-03, KT-04): Ghi điểm thưởng và xét nâng hạng     -> POST /api/m2/ghi-diem-xet-hang
 * DM-04 (KB-04, KT-01 phần cổng): Kiểm tra quyền vào cổng    -> GET  /api/m2/kiem-tra-quyen-vao-cong
 */
export function initModule2() {
  function fillSelect(select, items, valueKey, labelFn) {
    if (!select) return;
    select.innerHTML = '';
    for (const item of items) {
      const opt = document.createElement('option');
      opt.value = String(item[valueKey]);
      opt.textContent = labelFn(item);
      select.appendChild(opt);
    }
  }

  function renderKV(el, pairs) {
    const rows = pairs.map(([label, value, isCode]) => ({
      ThongTin: label,
      GiaTri:
        value === null || value === undefined || value === ''
          ? '—'
          : isCode
            ? String(value)
            : value,
    }));
    const wrap = document.createElement('div');
    renderTable(wrap, rows, {
      columns: ['ThongTin', 'GiaTri'],
      labels: { ThongTin: 'Thông tin', GiaTri: 'Giá trị' },
    });
    el.appendChild(wrap);
  }

  function appendHeading(el, text) {
    const p = document.createElement('p');
    p.className = 'muted';
    p.textContent = text;
    el.appendChild(p);
  }

  // ------------------------------------------------------------------
  // DM-01: Đăng ký hội viên và mua gói đầu tiên
  // ------------------------------------------------------------------
  const dm01Form = document.getElementById('m2Dm01Form');
  const dm01Result = document.getElementById('m2Dm01Result');
  let m2Meta = null;

  function renderNhanVien() {
    const cnSel = document.getElementById('m2Dm01MaCN');
    const nvSel = document.getElementById('m2Dm01MaNVLap');
    if (!cnSel || !nvSel) return;
    const maCN = Number(cnSel.value);
    const rows = (m2Meta?.nhanVien || []).filter((nv) => Number(nv.MaCN) === maCN);
    fillSelect(nvSel, rows, 'MaNV', (nv) => `${nv.MaNV} - ${nv.HoTen} (${nv.ChucVu})`);
  }

  async function loadDanhMuc() {
    try {
      const data = await api('/api/m2/danh-muc');
      m2Meta = data;
      fillSelect(
        document.getElementById('m2Dm01MaCN'),
        data.chiNhanh || [],
        'MaCN',
        (cn) => `${cn.MaCN} - ${cn.TenCN}`,
      );
      fillSelect(
        document.getElementById('m2Dm01MaGoi'),
        data.goiDichVu || [],
        'MaGoi',
        (g) => `${g.MaGoi} - ${g.TenGoi} (${g.ThoiHan} tháng, ${Number(g.GiaBan).toLocaleString('vi-VN')}đ)`,
      );
      renderNhanVien();
    } catch (err) {
      if (dm01Result) showErr(dm01Result, err);
    }
  }

  document.getElementById('m2Dm01MaCN')?.addEventListener('change', renderNhanVien);

  dm01Form?.addEventListener('submit', async (e) => {
    e.preventDefault();
    const btn = dm01Form.querySelector('button[type="submit"]');
    setBusy(btn, true, 'Đang xử lý...');
    try {
      const payload = formDataObj(dm01Form);
      const data = await api('/api/m2/dang-ky-mua-goi', {
        method: 'POST',
        body: JSON.stringify(payload),
      });
      showMsg(dm01Result, data.message, 'ok');
      const goi = data.goiDaMua;
      renderKV(dm01Result, [
        ['Mã hóa đơn', data.maHD, true],
        ['Mã hội viên', data.maHV, true],
        ['Hội viên', data.hoTenHV],
        ['Hạng hiện tại', data.hoaDon?.TenHang],
        ['Điểm tích lũy', data.hoaDon?.DiemTichLuy],
        ['Mã gói đã mua', data.maGoiDM, true],
        ['Gói dịch vụ', goi?.TenGoi],
        ['Hiệu lực gói', goi ? `${goi.NgayBatDau} → ${goi.NgayHetHan}` : null],
        ['Tổng tiền hàng', data.tongTienHang],
        ['Giảm giá theo hạng', data.giamGia],
        ['Số tiền thanh toán', data.soTienThanhToan],
        ['Điểm cộng thêm', data.soDiem],
      ]);
    } catch (err) {
      showErr(dm01Result, err);
    } finally {
      setBusy(btn, false);
    }
  });

  // ------------------------------------------------------------------
  // DM-03: Ghi điểm thưởng và xét nâng hạng
  // ------------------------------------------------------------------
  const dm03Form = document.getElementById('m2Dm03Form');
  const dm03Result = document.getElementById('m2Dm03Result');
  const dm03Select = document.getElementById('m2Dm03ChonHoaDon');
  let hoaDonGoiY = [];

  function fillChonHoaDon(rows) {
    hoaDonGoiY = rows || [];
    if (!dm03Select) return;
    dm03Select.innerHTML = '';
    const first = document.createElement('option');
    first.value = '';
    first.textContent = hoaDonGoiY.length
      ? `-- Chọn hóa đơn chưa ghi điểm (${hoaDonGoiY.length}) --`
      : '-- Không có hóa đơn chưa ghi điểm --';
    dm03Select.appendChild(first);
    hoaDonGoiY.forEach((row, idx) => {
      const opt = document.createElement('option');
      opt.value = String(idx);
      const tong = Number(row.TongTienHang || 0).toLocaleString('vi-VN');
      opt.textContent = `#${row.MaHD} - HV #${row.MaHV} ${row.HoTenHV || ''} - ${row.NgayLap} - ${tong}đ`;
      dm03Select.appendChild(opt);
    });
  }

  async function taiHoaDonChuaGhiDiem() {
    const data = await api('/api/m2/hoa-don-chua-ghi-diem');
    fillChonHoaDon(data.rows);
    return data.rows || [];
  }

  dm03Select?.addEventListener('change', () => {
    const row = hoaDonGoiY[Number(dm03Select.value)];
    if (!row) return;
    const set = (id, value) => {
      const el = document.getElementById(id);
      if (el) el.value = value;
    };
    set('m2Dm03MaHD', String(row.MaHD));
    set('m2Dm03MaHV', String(row.MaHV));
    set('m2Dm03TongTienHang', String(Math.round(Number(row.TongTienHang || 0))));
    set('m2Dm03NgayLap', String(row.NgayLap || '').slice(0, 10));
  });

  document.getElementById('btnM2Dm03LoadHoaDon')?.addEventListener('click', async () => {
    try {
      const rows = await taiHoaDonChuaGhiDiem();
      renderTable(dm03Result, rows, {
        labels: {
          MaHD: 'Mã hóa đơn',
          MaHV: 'Mã HV',
          HoTenHV: 'Hội viên',
          MaCN: 'Mã CN',
          NgayLap: 'Ngày lập',
          TongTienHang: 'Tổng tiền hàng',
        },
        empty: 'Không còn hóa đơn chưa ghi điểm.',
      });
    } catch (err) {
      showErr(dm03Result, err);
    }
  });

  dm03Form?.addEventListener('submit', async (e) => {
    e.preventDefault();
    const btn = dm03Form.querySelector('button[type="submit"]');
    setBusy(btn, true, 'Đang ghi điểm...');
    try {
      const payload = formDataObj(dm03Form);
      const data = await api('/api/m2/ghi-diem-xet-hang', {
        method: 'POST',
        body: JSON.stringify(payload),
      });
      showMsg(dm03Result, data.message, 'ok');
      renderKV(dm03Result, [
        ['Mã hóa đơn', data.maHD, true],
        ['Mã hội viên', data.maHV, true],
        ['Hội viên', data.hoiVien?.HoTenHV],
        ['Điểm ghi thêm', data.soDiem],
        ['Hạng mới', data.hangMoi != null ? (data.tenHangMoi || `#${data.hangMoi}`) : 'Không đổi hạng'],
        ['Điểm tích lũy', data.hoiVien?.DiemTichLuy],
        ['Hạng hiện tại', data.hoiVien?.HangHienTai],
      ]);
      if (data.lichSuHang?.length) {
        appendHeading(dm03Result, 'Lịch sử hạng gần đây');
        const wrap = document.createElement('div');
        renderTable(wrap, data.lichSuHang, {
          labels: { ThoiDiemHieuLuc: 'Thời điểm hiệu lực', TenHang: 'Hạng' },
        });
        dm03Result.appendChild(wrap);
      }
      // Hóa đơn vừa ghi điểm không còn nằm trong danh sách gợi ý.
      taiHoaDonChuaGhiDiem().catch(() => {});
    } catch (err) {
      showErr(dm03Result, err);
    } finally {
      setBusy(btn, false);
    }
  });

  // ------------------------------------------------------------------
  // DM-04: Kiểm tra quyền vào cổng (dùng fn_CoGoiHieuLuc)
  // ------------------------------------------------------------------
  const dm04Form = document.getElementById('m2Dm04Form');
  const dm04Result = document.getElementById('m2Dm04Result');

  dm04Form?.addEventListener('submit', async (e) => {
    e.preventDefault();
    const btn = dm04Form.querySelector('button[type="submit"]');
    setBusy(btn, true, 'Đang kiểm tra...');
    try {
      const payload = formDataObj(dm04Form);
      const qs = new URLSearchParams();
      qs.set('maHV', payload.maHV);
      if (payload.ngay) qs.set('ngay', payload.ngay);
      const data = await api(`/api/m2/kiem-tra-quyen-vao-cong?${qs.toString()}`);
      showMsg(dm04Result, data.message, data.duocVao ? 'ok' : 'err');
      renderKV(dm04Result, [
        ['Hội viên', data.hoTenHV ? `#${data.maHV} - ${data.hoTenHV}` : `#${data.maHV} (không tìm thấy)`],
        ['Ngày kiểm tra', data.ngay],
        ['Quyền vào cổng', data.duocVao ? 'ĐƯỢC VÀO (MỞ cổng)' : 'KHÔNG ĐƯỢC VÀO (ĐÓNG cổng)'],
        ['Giá trị fn_CoGoiHieuLuc', data.coGoiHieuLuc],
        ['Số gói còn hiệu lực', data.goiConHieuLuc?.length ?? 0],
      ]);
      if (data.goiConHieuLuc?.length) {
        appendHeading(dm04Result, 'Các gói còn hiệu lực');
        const wrap = document.createElement('div');
        renderTable(wrap, data.goiConHieuLuc, {
          labels: {
            MaGoiDM: 'Mã gói ĐM',
            TenGoi: 'Gói dịch vụ',
            NgayBatDau: 'Bắt đầu',
            NgayHetHan: 'Hết hạn',
            TrangThai: 'Trạng thái',
          },
        });
        dm04Result.appendChild(wrap);
      }
    } catch (err) {
      showErr(dm04Result, err);
    } finally {
      setBusy(btn, false);
    }
  });

  function dienVaKiemTra(maHV) {
    const input = document.getElementById('m2Dm04MaHV');
    if (!input) return;
    input.value = String(maHV);
    if (dm04Form && typeof dm04Form.requestSubmit === 'function') {
      dm04Form.requestSubmit();
    }
  }
  document.getElementById('btnM2Dm04PresetCoGoi')?.addEventListener('click', () => dienVaKiemTra(1));
  document.getElementById('btnM2Dm04PresetHetGoi')?.addEventListener('click', () => dienVaKiemTra(8));

  // Khởi tạo dữ liệu cho các form.
  loadDanhMuc();
  taiHoaDonChuaGhiDiem().catch(() => {});
}
