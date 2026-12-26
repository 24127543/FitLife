const express = require('express');
const { sql, getPool, sendErr, asInt, asDateStr, asMoney } = require('./_utils');

/**
 * WORKPLACE: app/routes/module3.js
 * Phân công: xem docs/Phan_cong_GĐ2.md (M3 - Check-in & PT)
 * DM-05 (KB-05, KT-01 phần check-in): Ghi nhận check-in/check-out (Thêm/Cập nhật)
 * DM-06 (KB-06, KT-05): Đặt lịch PT, chống trùng lịch (Thêm)
 * DM-07 (KB-07, KT-05): Hủy/đổi lịch PT (Cập nhật)
 * DM-08 (KB-07, KT-05): Hoàn thành và đánh giá buổi PT (Cập nhật)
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
          'scripts/02_programmability/40_procs_checkin_report.sql',
          'scripts/01_schema/03_partition_checkin.sql',
          'scripts/01_schema/02_indexes.sql',
          'scripts/02_programmability/90_triggers.sql',
          'scripts/04_tests/40_test_checkin_partition.sql',
          'scripts/04_tests/05_constraint_rb38.sql'
        ]
      },
      endpoints: [
        { method: 'POST', path: '/api/m3/check-in-out', dm: 'DM-05', sp: 'sp_GhiNhanCheckInOut' },
        { method: 'POST', path: '/api/m3/dat-lich-pt', dm: 'DM-06', sp: 'sp_DatLichPT' },
        { method: 'POST', path: '/api/m3/huy-doi-lich-pt', dm: 'DM-07', sp: 'sp_HuyDoiLichPT' },
        { method: 'POST', path: '/api/m3/hoan-thanh-danh-gia-pt', dm: 'DM-08', sp: 'sp_HoanThanhDanhGiaPT' }
      ]
    });
  });

  // TODO DM-05: POST /check-in-out -> EXEC dbo.sp_GhiNhanCheckInOut
  // TODO DM-06: POST /dat-lich-pt -> EXEC dbo.sp_DatLichPT
  // TODO DM-07: POST /huy-doi-lich-pt -> EXEC dbo.sp_HuyDoiLichPT
  // TODO DM-08: POST /hoan-thanh-danh-gia-pt -> EXEC dbo.sp_HoanThanhDanhGiaPT

  router.use((_req, res) => {
    sendErr(res, new Error('M3 (Check-in & Lịch PT) chưa được cài đặt. Xem /api/m3/_info và docs/Phan_cong_GĐ2.md.'), 501);
  });
  return router;
};
