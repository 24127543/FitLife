import { api, showMsg, showErr, setBusy, renderTable, formDataObj } from './common.js';

/**
 * WORKPLACE: app/public/js/module3.js
 * Phân công: docs/Phan_cong_GĐ2.md (M3 - Check-in & PT)
 * DM-05 (KB-05, KT-01 phần check-in): Ghi nhận check-in/check-out (Thêm/Cập nhật) -> POST /api/m3/check-in-out
 * DM-06 (KB-06, KT-05): Đặt lịch PT, chống trùng lịch (Thêm)                    -> POST /api/m3/dat-lich-pt
 * DM-07 (KB-07, KT-05): Hủy/đổi lịch PT (Cập nhật)                              -> POST /api/m3/huy-doi-lich-pt
 * DM-08 (KB-07, KT-05): Hoàn thành và đánh giá buổi PT (Cập nhật)               -> POST /api/m3/hoan-thanh-danh-gia-pt
 * SQL gợi ý: scripts/02_programmability/40_procs_checkin_report.sql, scripts/01_schema/03_partition_checkin.sql
 */
export function initModule3() {
  async function showInfo(panelId) {
    const el = document.getElementById(panelId);
    if (!el) return;
    try {
      const data = await api('/api/m3/_info');
      showMsg(el, `Chưa cài đặt UI. Workplace: ${data.workplace.route} + ${data.workplace.ui}. Xem docs/Phan_cong_GĐ2.md.`, 'info');
    } catch (err) {
      showErr(el, err);
    }
  }

  document.getElementById('btnM3InfoDm05')?.addEventListener('click', () => showInfo('m3Dm05Result'));
  document.getElementById('btnM3InfoDm06')?.addEventListener('click', () => showInfo('m3Dm06Result'));
  document.getElementById('btnM3InfoDm07')?.addEventListener('click', () => showInfo('m3Dm07Result'));
  document.getElementById('btnM3InfoDm08')?.addEventListener('click', () => showInfo('m3Dm08Result'));

  // TODO DM-05: submit form -> POST /api/m3/check-in-out
  // TODO DM-06: submit form -> POST /api/m3/dat-lich-pt
  // TODO DM-07: submit form -> POST /api/m3/huy-doi-lich-pt
  // TODO DM-08: submit form -> POST /api/m3/hoan-thanh-danh-gia-pt
}
