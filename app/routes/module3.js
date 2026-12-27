const express = require('express');
const { sql, getPool, sendErr, asInt } = require('./_utils');

function asDateTimeStr(value, name) {
  if (value === undefined || value === null || String(value).trim() === '') return null;
  const s = String(value).trim().replace(' ', 'T');
  const d = new Date(s);
  if (Number.isNaN(d.getTime())) {
    throw new Error(`${name} không phải định dạng ngày giờ hợp lệ.`);
  }
  return s.length === 16 ? `${s}:00` : s;
}

function asSqlDateTime2(value, name) {
  const s = asDateTimeStr(value, name);
  if (!s) return null;

  const hasTimezone = /(?:Z|[+-]\d{2}:?\d{2})$/i.test(s);
  const sqlValue = hasTimezone ? s : `${s.includes('T') ? s : `${s}T00:00:00`}Z`;
  const date = new Date(sqlValue);
  if (Number.isNaN(date.getTime())) {
    throw new Error(`${name} không phải định dạng ngày giờ hợp lệ.`);
  }
  return date;
}

/**
 * M3 (Tony - Check-in & Lịch PT, theo Báo cáo GĐ2)
 * DM-05 (KB-05, KT-01 phần check-in): POST /api/m3/check-in-out -> sp_GhiNhanCheckInOut
 * DM-06 (KB-06, KT-05): POST /api/m3/dat-lich-pt -> sp_DatLichPT
 * DM-07 (KB-07, KT-05): POST /api/m3/huy-doi-lich-pt -> sp_HuyDoiLichPT
 * DM-08 (KB-07, KT-05): POST /api/m3/hoan-thanh-danh-gia-pt -> sp_HoanThanhDanhGiaPT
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
      endpoints: [
        { method: 'POST', path: '/api/m3/check-in-out', dm: 'DM-05', sp: 'sp_GhiNhanCheckInOut' },
        { method: 'POST', path: '/api/m3/dat-lich-pt', dm: 'DM-06', sp: 'sp_DatLichPT' },
        { method: 'POST', path: '/api/m3/huy-doi-lich-pt', dm: 'DM-07', sp: 'sp_HuyDoiLichPT' },
        { method: 'POST', path: '/api/m3/hoan-thanh-danh-gia-pt', dm: 'DM-08', sp: 'sp_HoanThanhDanhGiaPT' }
      ]
    });
  });

  router.get('/check-in-recent', async (req, res) => {
    try {
      const pool = await getPool();
      const request = pool.request();
      let where = 'WHERE 1=1';
      if (req.query.maHV) {
        request.input('MaHV', sql.Int, asInt(req.query.maHV, 'maHV'));
        where += ' AND ci.MaHV = @MaHV';
      }
      if (req.query.maCN) {
        request.input('MaCN', sql.Int, asInt(req.query.maCN, 'maCN'));
        where += ' AND ci.MaCN = @MaCN';
      }
      const r = await request.query(`
        SELECT TOP (30)
          ci.MaCheckIn, ci.MaHV, hv.HoTenHV, ci.MaCN, cn.TenCN,
          ci.MaThietBi, tb.TenThietBi, ci.ThoiGianVao, ci.ThoiGianRa
        FROM dbo.CheckIn AS ci
        JOIN dbo.HoiVien AS hv ON hv.MaHV = ci.MaHV
        JOIN dbo.ChiNhanh AS cn ON cn.MaCN = ci.MaCN
        LEFT JOIN dbo.ThietBi AS tb ON tb.MaThietBi = ci.MaThietBi
        ${where}
        ORDER BY ci.MaCheckIn DESC, ci.ThoiGianVao DESC;
      `);
      res.json({ ok: true, rows: r.recordset });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // DM-05: Ghi nhận check-in / check-out
  router.post('/check-in-out', async (req, res) => {
    try {
      const maHV = asInt(req.body.maHV, 'maHV');
      const maCN = asInt(req.body.maCN, 'maCN');
      const thoiGian = asSqlDateTime2(req.body.thoiGian, 'thoiGian');
      const maThietBi = (req.body.maThietBi && String(req.body.maThietBi).trim()) || null;
      const loaiThaoTac = (req.body.loaiThaoTac && String(req.body.loaiThaoTac).trim().toUpperCase()) || 'AUTO';

      const pool = await getPool();
      const r = await pool.request()
        .input('MaHV', sql.Int, maHV)
        .input('MaCN', sql.Int, maCN)
        .input('ThoiGian', sql.DateTime2(3), thoiGian)
        .input('MaThietBi', sql.VarChar(10), maThietBi)
        .input('LoaiThaoTac', sql.NVarChar(10), loaiThaoTac)
        .output('MaCheckIn', sql.BigInt)
        .output('HanhDong', sql.NVarChar(10))
        .execute('dbo.sp_GhiNhanCheckInOut');

      const row = r.recordset?.[0] || null;
      const action = r.output.HanhDong || row?.HanhDong;
      const msg = action === 'CHECKIN'
        ? `Check-in thành công cho hội viên #${maHV} tại chi nhánh #${maCN} (thiết bị ${row?.MaThietBi || maThietBi || 'tự động'}).`
        : action === 'IGNORED'
          ? `Quét lặp trong vòng 60 giây cho hội viên #${maHV} — bỏ qua.`
          : `Check-out thành công cho hội viên #${maHV} (lượt #${r.output.MaCheckIn ?? row?.MaCheckIn}).`;

      res.json({
        ok: true,
        action,
        maCheckIn: r.output.MaCheckIn ?? row?.MaCheckIn ?? null,
        row,
        message: msg
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  router.get('/lich-hen-pt', async (req, res) => {
    try {
      const pool = await getPool();
      const request = pool.request();
      let where = 'WHERE 1=1';
      if (req.query.maHLV) {
        request.input('MaHLV', sql.Int, asInt(req.query.maHLV, 'maHLV'));
        where += ' AND lh.MaHLV = @MaHLV';
      }
      if (req.query.maGoiDM) {
        request.input('MaGoiDM', sql.Int, asInt(req.query.maGoiDM, 'maGoiDM'));
        where += ' AND lh.MaGoiDM = @MaGoiDM';
      }
      const r = await request.query(`
        SELECT TOP (30)
          lh.MaLichHen, lh.MaGoiDM, COALESCE(lh.MaHV, dm.MaHV) AS MaHV, hv.HoTenHV,
          lh.MaHLV, nv.HoTen AS TenHLV, lh.MaCN, cn.TenCN,
          lh.ThoiGianBatDau, lh.ThoiGianKetThuc, lh.TrangThai,
          dg.DiemDanhGia, dg.NhanXet
        FROM dbo.LichHenPT AS lh
        JOIN dbo.GoiDaMua AS dm ON dm.MaGoiDM = lh.MaGoiDM
        JOIN dbo.HoiVien AS hv ON hv.MaHV = COALESCE(lh.MaHV, dm.MaHV)
        LEFT JOIN dbo.NhanVien AS nv ON nv.MaNV = lh.MaHLV
        LEFT JOIN dbo.ChiNhanh AS cn ON cn.MaCN = lh.MaCN
        LEFT JOIN dbo.DanhGiaHLV AS dg ON dg.MaLichHen = lh.MaLichHen
        ${where}
        ORDER BY lh.MaLichHen DESC;
      `);
      res.json({ ok: true, rows: r.recordset });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // DM-06: Đặt lịch PT (chống Overbooking KT-05)
  router.post('/dat-lich-pt', async (req, res) => {
    try {
      const maGoiDM = asInt(req.body.maGoiDM, 'maGoiDM');
      const maHLV = asInt(req.body.maHLV, 'maHLV');
      const maCN = asInt(req.body.maCN, 'maCN');
      const thoiGianBatDau = asSqlDateTime2(req.body.thoiGianBatDau, 'thoiGianBatDau');
      if (!thoiGianBatDau) throw new Error('thoiGianBatDau là bắt buộc.');
      const thoiLuongPhut = req.body.thoiLuongPhut ? asInt(req.body.thoiLuongPhut, 'thoiLuongPhut') : 60;

      const pool = await getPool();
      const r = await pool.request()
        .input('MaGoiDM', sql.Int, maGoiDM)
        .input('MaHLV', sql.Int, maHLV)
        .input('MaCN', sql.Int, maCN)
        .input('ThoiGianBatDau', sql.DateTime2(3), thoiGianBatDau)
        .input('ThoiLuongPhut', sql.SmallInt, thoiLuongPhut)
        .output('MaLichHen', sql.BigInt)
        .execute('dbo.sp_DatLichPT');

      res.json({
        ok: true,
        maLichHen: r.output.MaLichHen,
        row: r.recordset?.[0] || null,
        message: `Đã đặt lịch PT #${r.output.MaLichHen} thành công.`
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // DM-07: Hủy hoặc đổi lịch PT
  router.post('/huy-doi-lich-pt', async (req, res) => {
    try {
      const maLichHen = asInt(req.body.maLichHen, 'maLichHen');
      const hanhDong = String(req.body.hanhDong || '').trim().toUpperCase();
      if (!['HUY', 'DOI'].includes(hanhDong)) {
        throw new Error('hanhDong phải là HUY hoặc DOI.');
      }
      const thoiGianBatDauMoi = asSqlDateTime2(req.body.thoiGianBatDauMoi, 'thoiGianBatDauMoi');
      const maHLVMoi = req.body.maHLVMoi ? asInt(req.body.maHLVMoi, 'maHLVMoi') : null;
      const maCNMoi = req.body.maCNMoi ? asInt(req.body.maCNMoi, 'maCNMoi') : null;
      const thoiLuongPhut = req.body.thoiLuongPhut ? asInt(req.body.thoiLuongPhut, 'thoiLuongPhut') : 60;

      const pool = await getPool();
      const r = await pool.request()
        .input('MaLichHen', sql.BigInt, maLichHen)
        .input('HanhDong', sql.NVarChar(10), hanhDong)
        .input('ThoiGianBatDauMoi', sql.DateTime2(3), thoiGianBatDauMoi)
        .input('MaHLVMoi', sql.Int, maHLVMoi)
        .input('MaCNMoi', sql.Int, maCNMoi)
        .input('ThoiLuongPhut', sql.SmallInt, thoiLuongPhut)
        .execute('dbo.sp_HuyDoiLichPT');

      res.json({
        ok: true,
        row: r.recordset?.[0] || null,
        message: hanhDong === 'HUY'
          ? `Đã hủy lịch hẹn PT #${maLichHen}.`
          : `Đã đổi lịch hẹn PT #${maLichHen} thành công.`
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // DM-08: Hoàn thành và đánh giá buổi PT
  router.post('/hoan-thanh-danh-gia-pt', async (req, res) => {
    try {
      const maLichHen = asInt(req.body.maLichHen, 'maLichHen');
      const diemDanhGia = (req.body.diemDanhGia !== undefined && req.body.diemDanhGia !== '')
        ? asInt(req.body.diemDanhGia, 'diemDanhGia')
        : null;
      const nhanXet = (req.body.nhanXet && String(req.body.nhanXet).trim()) || null;

      const pool = await getPool();
      const r = await pool.request()
        .input('MaLichHen', sql.BigInt, maLichHen)
        .input('DiemDanhGia', sql.TinyInt, diemDanhGia)
        .input('NhanXet', sql.NVarChar(500), nhanXet)
        .execute('dbo.sp_HoanThanhDanhGiaPT');

      res.json({
        ok: true,
        row: r.recordset?.[0] || null,
        message: `Đã xác nhận hoàn thành buổi tập #${maLichHen}.`
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  return router;
};
