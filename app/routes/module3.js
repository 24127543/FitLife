const express = require('express');
const { sendErr } = require('./_utils');

/**
 * WORKPLACE: app/routes/module3.js
 * Phân công: xem docs/Phan_cong_GĐ2.md (M3 - Check-in & PT)
 * DM-05 (KB-05, KT-01 phần check-in): Ghi nhận check-in/check-out (Thêm/Cập nhật)
 * DM-06 (KB-06, KT-05): Đặt lịch PT, chống trùng lịch (Thêm)
 * DM-07 (KB-07, KT-05): Hủy/đổi lịch PT (Cập nhật)
 * DM-08 (KB-07, KT-05): Hoàn thành và đánh giá buổi PT (Cập nhật)
 *
 * Trạng thái: schema (LichHenPT, DanhGiaHLV, CheckIn + partition CheckIn) đã có;
 * các thủ tục M3 (sp_GhiNhanCheckInOut, sp_DatLichPT, sp_HuyDoiLichPT,
 * sp_HoanThanhDanhGiaPT) mới là đề xuất trong báo cáo, chưa cài trong
 * 02_programmability/40_procs_checkin_report.sql.
 */
module.exports = function module3Routes() {
  const router = express.Router();

  router.get('/_info', (_req, res) => {
    res.json({
      ok: true,
      module: 'M3',
      scope: 'Check-in & Lịch PT',
      kbs: ['KB-05', 'KB-06', 'KB-07'],
      dms: ['DM-05', 'DM-06', 'DM-07', 'DM-08'],
      kts: ['KT-01 (phần check-in)', 'KT-05'],
      workplace: {
        route: 'app/routes/module3.js',
        ui: 'app/public/js/module3.js',
        sql: [
          'scripts/01_schema/01_tables.sql',
          'scripts/01_schema/03_partition_checkin.sql',
          'scripts/01_schema/02_indexes.sql',
          'scripts/02_programmability/90_triggers.sql'
        ]
      },
      implementedObjects: {
        tables: ['LichHenPT', 'DanhGiaHLV', 'CheckIn'],
        partition: 'CheckIn (pf_CheckIn_ThoiGianVao / ps_CheckIn_ThoiGianVao, tạo 37 partition tháng)',
        indexes: [
          'IX_Filtered_CheckIn_MaHV_DangMo',
          'IX_LichHenPT_MaHLV_ThoiGian',
          'IX_LichHenPT_HV_Gio',
          'IX_LichHenPT_ThoiGianBatDau_MaHLV',
          'IX_DanhGiaHLV_MaLichHen'
        ]
      },
      proposedObjects: ['sp_GhiNhanCheckInOut', 'sp_DatLichPT', 'sp_HuyDoiLichPT', 'sp_HoanThanhDanhGiaPT'],
      note: 'Các thủ tục M3 chưa được cài đặt trong 40_procs_checkin_report.sql; router /api/m3 trả 501.'
    });
  });

  router.use((_req, res) => {
    sendErr(res, new Error('M3 (Check-in & Lịch PT) chưa có thủ tục/endpoint HTTP trong bản demo hiện tại. Xem /api/m3/_info và docs/Phan_cong_GĐ2.md.'), 501);
  });
  return router;
};
