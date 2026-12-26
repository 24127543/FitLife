import { api, showMsg, showErr, setBusy, renderTable, formDataObj } from './common.js';

/**
 * WORKPLACE: app/public/js/module2.js
 * Phân công: docs/Phan_cong_GĐ2.md (M2 - Hội viên & Loyalty)
 * DM-01 (KB-01, KT-02): Đăng ký hội viên và mua gói đầu tiên (Thêm)          -> POST /api/m2/dang-ky-mua-goi
 * DM-03 (KB-03, KT-04): Ghi điểm thưởng và xét nâng hạng (Cập nhật)         -> POST /api/m2/ghi-diem-xet-hang
 * DM-04 (KB-04, KT-01 phần cổng): Kiểm tra quyền vào cổng (Tìm kiếm)        -> GET  /api/m2/kiem-tra-quyen-vao-cong
 * SQL gợi ý: scripts/02_programmability/10_procs_membership.sql
 */
export function initModule2() {
  async function showInfo(panelId) {
    const el = document.getElementById(panelId);
    if (!el) return;
    try {
      const data = await api('/api/m2/_info');
      showMsg(el, `Chưa cài đặt UI. Workplace: ${data.workplace.route} + ${data.workplace.ui}. Xem docs/Phan_cong_GĐ2.md.`, 'info');
    } catch (err) {
      showErr(el, err);
    }
  }

  document.getElementById('btnM2InfoDm01')?.addEventListener('click', () => showInfo('m2Dm01Result'));
  document.getElementById('btnM2InfoDm03')?.addEventListener('click', () => showInfo('m2Dm03Result'));
  document.getElementById('btnM2InfoDm04')?.addEventListener('click', () => showInfo('m2Dm04Result'));

  // TODO DM-01: submit form -> POST /api/m2/dang-ky-mua-goi
  // TODO DM-03: submit form -> POST /api/m2/ghi-diem-xet-hang
  // TODO DM-04: submit form -> GET  /api/m2/kiem-tra-quyen-vao-cong
}
