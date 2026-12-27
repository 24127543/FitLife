const express = require('express');
const {
  sql,
  getPool,
  sendErr,
  asInt,
  asDateStr,
  asMoney,
} = require('./_utils');

/**
 * WORKPLACE: app/routes/module2.js
 * Phân công: xem docs/Phan_cong_GĐ2.md (M2 - Hội viên & Loyalty)
 * DM-01 (KB-01, KT-02): Đăng ký hội viên và mua gói đầu tiên (Thêm)
 * DM-03 (KB-03, KT-04): Ghi điểm thưởng và xét nâng hạng (Cập nhật)
 * DM-04 (KB-04, KT-01 phần cổng): Kiểm tra quyền vào cổng (Tìm kiếm)
 *
 * Đối tượng CSDL sử dụng:
 *  - dbo.usp_ThanhToan_HoaDon (gọi nội bộ usp_DangKy_HV, usp_Tao_GoiDaMua, usp_Loyalty_GhiDiem)
 *  - dbo.usp_Loyalty_GhiDiem
 *  - dbo.fn_CoGoiHieuLuc (thay cho sp_KiemTraQuyenVaoCong)
 */
module.exports = function module2Routes() {
  const router = express.Router();

  // Kiểm tra CCCD đúng 12 chữ số (khớp CK_HoiVien_CCCD trong 01_tables.sql)
  function asCCCD(value, name) {
    if (typeof value !== 'string' || !/^\d{12}$/.test(value)) {
      throw new Error(`${name} phải gồm đúng 12 chữ số.`);
    }
    return value;
  }

  // Kiểm tra SĐT đúng 10 chữ số, bắt đầu bằng 0 (khớp CK_HoiVien_SDT)
  function asSDT(value, name) {
    if (typeof value !== 'string' || !/^0\d{9}$/.test(value)) {
      throw new Error(`${name} phải gồm đúng 10 chữ số và bắt đầu bằng 0.`);
    }
    return value;
  }

  // Chuyển chuỗi ISO datetime tùy chọn thành đối tượng Date (giữ nguyên giờ tường
  // theo UTC) để truyền cho sql.DateTime2(3) mà không bị tedious lệch múi giờ -7h.
  // Trả về null khi không truyền → SQL dùng SYSDATETIME().
  function asDateTime2(value, name) {
    if (value === undefined || value === null || value === '') return null;
    if (typeof value !== 'string') {
      throw new Error(`${name} phải là chuỗi ISO datetime hợp lệ (vd: 2026-06-01T00:00:01).`);
    }
    const m = value
      .trim()
      .match(/^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})(?::(\d{2})(?:\.(\d{1,3}))?)?(?:Z)?$/);
    if (!m) {
      throw new Error(`${name} phải là chuỗi ISO datetime hợp lệ (vd: 2026-06-01T00:00:01).`);
    }
    const [, y, mo, d, h, mi, s = '00', ms = '0'] = m;
    const parsed = new Date(`${y}-${mo}-${d}T${h}:${mi}:${s}.${ms.padEnd(3, '0')}Z`);
    if (
      Number.isNaN(parsed.getTime()) ||
      parsed.getUTCFullYear() !== Number(y) ||
      parsed.getUTCMonth() + 1 !== Number(mo) ||
      parsed.getUTCDate() !== Number(d)
    ) {
      throw new Error(`${name} không phải ngày/giờ hợp lệ.`);
    }
    return parsed;
  }

  // Mở transaction cho các proc con (usp_Loyalty_GhiDiem), tự COMMIT khi thành công
  // / ROLLBACK khi lỗi. Lưu ý: mssql v11 Transaction không có thuộc tính `isActive`.
  async function withTransaction(callback) {
    const pool = await getPool();
    const transaction = pool.transaction();
    await transaction.begin();
    let rolledBack = false;
    transaction.on('rollback', () => {
      rolledBack = true;
    });
    try {
      const result = await callback(transaction.request());
      await transaction.commit();
      return result;
    } catch (err) {
      if (!rolledBack && !transaction._aborted) {
        await transaction.rollback().catch(() => {});
      }
      throw err;
    }
  }

  router.get('/_info', (_req, res) => {
    res.json({
      ok: true,
      module: 'M2',
      scope: 'Hội viên & Loyalty',
      kbs: ['KB-01', 'KB-03', 'KB-04'],
      dms: ['DM-01', 'DM-03', 'DM-04'],
      kts: ['KT-01 (phần cổng)', 'KT-02', 'KT-04'],
      workplace: {
        route: 'app/routes/module2.js',
        ui: 'app/public/js/module2.js',
        sql: [
          'scripts/02_programmability/00_functions.sql',
          'scripts/02_programmability/10_procs_membership.sql',
          'scripts/01_schema/02_indexes.sql',
          'scripts/02_programmability/90_triggers.sql',
        ],
      },
      implementedObjects: {
        functions: ['fn_CoGoiHieuLuc', 'fn_TraHang_TyLeGiam', 'fn_TienIchChoLoaiGoi', 'fn_SoBuoiPTConLai'],
        procedures: ['usp_ThanhToan_HoaDon', 'usp_DangKy_HV', 'usp_Tao_GoiDaMua', 'usp_Loyalty_GhiDiem'],
        triggers: ['trg_HoiVien_CamXoa', 'trg_GoiDaMua_BaoVe', 'trg_LichSuHang_BaoVe', 'trg_LichSuDiem_BaoVe', 'trg_GoiDichVu_KhoaThongSo'],
      },
      demoEndpoints: {
        routeFile: 'app/routes/module2.js',
        endpoints: [
          { method: 'GET', path: '/api/m2/danh-muc', note: 'Chi nhánh, gói dịch vụ, nhân viên bán hàng/lễ tân hợp lệ' },
          { method: 'POST', path: '/api/m2/dang-ky-mua-goi', sp: 'usp_ThanhToan_HoaDon' },
          { method: 'POST', path: '/api/m2/ghi-diem-xet-hang', sp: 'usp_Loyalty_GhiDiem' },
          { method: 'GET', path: '/api/m2/hoa-don-chua-ghi-diem' },
          { method: 'GET', path: '/api/m2/kiem-tra-quyen-vao-cong', fn: 'fn_CoGoiHieuLuc' },
        ],
      },
      note: 'DM-04 dùng fn_CoGoiHieuLuc(@MaHV, @HomNay) thay cho sp_KiemTraQuyenVaoCong (chưa cài).',
    });
  });

  // =====================================================================
  // DM-01 (KB-01, KT-02): Đăng ký hội viên và mua gói đầu tiên
  // =====================================================================

  // GET /api/m2/danh-muc
  // Trả về danh sách chi nhánh đang hoạt động, gói dịch vụ và cặp nhân viên
  // (Lễ tân / Nhân viên bán hàng) đang làm việc tại chi nhánh để đổ vào form.
  router.get('/danh-muc', async (_req, res) => {
    try {
      const pool = await getPool();
      const chiNhanh = await pool.request().query(`
        SELECT MaCN, TenCN
        FROM dbo.ChiNhanh
        WHERE TrangThai = N'Đang hoạt động'
        ORDER BY MaCN;
      `);
      const goiDichVu = await pool.request().query(`
        SELECT MaGoi, TenGoi, LoaiGoi, ThoiHan, SoBuoiPT, GiaBan
        FROM dbo.GoiDichVu
        ORDER BY MaGoi;
      `);
      const nhanVien = await pool.request().query(`
        SELECT DISTINCT nv.MaNV, nv.HoTen, nv.ChucVu, ls.MaCN
        FROM dbo.NhanVien AS nv
        JOIN dbo.LichSuCongTac AS ls
          ON ls.MaNV = nv.MaNV AND ls.NgayKetThuc IS NULL
        JOIN dbo.ChiNhanh AS cn
          ON cn.MaCN = ls.MaCN
        WHERE nv.TrangThai = N'Đang làm'
          AND nv.ChucVu IN (N'Nhân viên bán hàng', N'Lễ tân')
          AND cn.TrangThai = N'Đang hoạt động'
        ORDER BY ls.MaCN, nv.MaNV;
      `);
      res.json({
        ok: true,
        chiNhanh: chiNhanh.recordset,
        goiDichVu: goiDichVu.recordset,
        nhanVien: nhanVien.recordset,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // POST /api/m2/dang-ky-mua-goi
  // Gọi dbo.usp_ThanhToan_HoaDon với 1 dòng gói (MaGoi, SoLuong = 1):
  //   - Khách mới: usp_DangKy_HV tạo hồ sơ + hạng Silver
  //   - Lập HoaDon + ChiTietHoaDon + ChiTietHoaDonGoi (giảm giá theo hạng)
  //   - usp_Tao_GoiDaMua tạo GoiDaMua (kiểm tra chi nhánh/tiện ích)
  //   - usp_Loyalty_GhiDiem cộng điểm + xét hạng
  // Tất cả trong 1 transaction do proc tự quản lý → lỗi thì rollback, không dữ liệu treo.
  router.post('/dang-ky-mua-goi', async (req, res) => {
    try {
      const hoTenHV = req.body?.hoTenHV;
      const gioiTinh = req.body?.gioiTinh;
      const ngaySinh = asDateStr(req.body?.ngaySinh, 'ngaySinh');
      const cccd = asCCCD(req.body?.cccd, 'cccd');
      const sdtHV = asSDT(req.body?.sdtHV, 'sdtHV');
      const email =
        typeof req.body?.email === 'string' && req.body.email.trim()
          ? req.body.email.trim()
          : null;
      const maGoi = asInt(req.body?.maGoi, 'maGoi');
      const maCN = asInt(req.body?.maCN, 'maCN');
      const maNVLap = asInt(req.body?.maNVLap, 'maNVLap');
      const hinhThucThanhToan =
        typeof req.body?.hinhThucThanhToan === 'string' && req.body.hinhThucThanhToan.trim()
          ? req.body.hinhThucThanhToan.trim()
          : 'Tiền mặt';
      const now = asDateTime2(req.body?.now, 'now');

      if (typeof hoTenHV !== 'string' || !hoTenHV.trim() || hoTenHV.trim().length > 100) {
        throw new Error('hoTenHV không được để trống và tối đa 100 ký tự.');
      }
      if (!['Nam', 'Nữ', 'Khác'].includes(gioiTinh)) {
        throw new Error('gioiTinh phải là Nam, Nữ hoặc Khác.');
      }
      if (email !== null && (email.length > 100 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email))) {
        throw new Error('email không đúng định dạng hoặc vượt quá 100 ký tự.');
      }
      if (maGoi < 1 || maCN < 1 || maNVLap < 1) {
        throw new Error('maGoi, maCN và maNVLap phải là số nguyên dương.');
      }
      if (!['Tiền mặt', 'VNPay', 'Thẻ'].includes(hinhThucThanhToan)) {
        throw new Error('hinhThucThanhToan phải là Tiền mặt, VNPay hoặc Thẻ.');
      }
      if (now) {
        const ngayLap = now.toISOString().slice(0, 10);
        if (ngaySinh > ngayLap) {
          throw new Error('ngaySinh phải nhỏ hơn hoặc bằng ngày lập hóa đơn.');
        }
      }

      // Dựng TVP dbo.tvp_DongHoaDon: 1 dòng gói dịch vụ.
      const dong = new sql.Table('dbo.tvp_DongHoaDon');
      dong.columns.add('STT', sql.SmallInt, { nullable: false });
      dong.columns.add('MaSP', sql.Int, { nullable: true });
      dong.columns.add('MaGoi', sql.Int, { nullable: true });
      dong.columns.add('SoLuong', sql.Int, { nullable: false });
      dong.rows.add(1, null, maGoi, 1);

      const pool = await getPool();
      const result = await pool
        .request()
        .input('MaNVLap', sql.Int, maNVLap)
        .input('MaCN', sql.Int, maCN)
        .input('Dong', sql.TVP, dong)
        .input('HinhThucThanhToan', sql.NVarChar(20), hinhThucThanhToan)
        .input('ThanhToanThanhCong', sql.Bit, 1)
        .input('HoTenHV', sql.NVarChar(100), hoTenHV.trim())
        .input('GioiTinh', sql.NVarChar(4), gioiTinh)
        .input('NgaySinh', sql.Date, ngaySinh)
        .input('CCCD', sql.VarChar(12), cccd)
        .input('SDTHV', sql.VarChar(10), sdtHV)
        .input('Email', sql.VarChar(100), email)
        .input('Now', sql.DateTime2(3), now)
        .output('MaHD', sql.Int)
        .output('TongTienHang', sql.Decimal(18, 0))
        .output('GiamGia', sql.Decimal(18, 0))
        .output('SoTienThanhToan', sql.Decimal(18, 0))
        .execute('dbo.usp_ThanhToan_HoaDon');

      const maHD = result.output.MaHD;
      if (result.returnValue === 1 || !maHD) {
        throw new Error('Thanh toán không thành công, không có hóa đơn nào được tạo.');
      }

      const hoaDon = await pool
        .request()
        .input('MaHD', sql.Int, maHD)
        .query(`
          SELECT hd.MaHD,
                 CONVERT(VARCHAR(10), hd.NgayLap, 23) AS NgayLap,
                 hd.MaCN,
                 hd.GiamGia,
                 hd.HinhThucThanhToan,
                 hd.MaHV,
                 hv.HoTenHV,
                 hv.DiemTichLuy,
                 ht.TenHang,
                 (SELECT so.SoDiem FROM dbo.LichSuDiem AS so WHERE so.MaHD = hd.MaHD) AS SoDiem
          FROM dbo.HoaDon AS hd
          JOIN dbo.HoiVien AS hv ON hv.MaHV = hd.MaHV
          OUTER APPLY (
            SELECT TOP (1) h.TenHang
            FROM dbo.LichSuHang AS l
            JOIN dbo.HangThanhVien AS h ON h.MaHang = l.MaHang
            WHERE l.MaHV = hv.MaHV
            ORDER BY l.ThoiDiemHieuLuc DESC
          ) AS ht
          WHERE hd.MaHD = @MaHD;
        `);
      const goi = await pool
        .request()
        .input('MaHD', sql.Int, maHD)
        .query(`
          SELECT g.MaGoiDM,
                 g.MaGoi,
                 gd.TenGoi,
                 gd.ThoiHan,
                 CONVERT(VARCHAR(10), g.NgayBatDau, 23) AS NgayBatDau,
                 CONVERT(VARCHAR(10), g.NgayHetHan, 23) AS NgayHetHan,
                 g.TrangThai
          FROM dbo.GoiDaMua AS g
          JOIN dbo.GoiDichVu AS gd ON gd.MaGoi = g.MaGoi
          WHERE g.MaHD = @MaHD
          ORDER BY g.MaGoiDM;
        `);

      const hdRow = hoaDon.recordset[0] || null;
      const goiRow = goi.recordset[0] || null;
      const soDiem = hdRow?.SoDiem ?? 0;

      res.json({
        ok: true,
        maHD,
        maHV: hdRow?.MaHV ?? null,
        maGoiDM: goiRow?.MaGoiDM ?? null,
        hoTenHV: hdRow?.HoTenHV ?? null,
        tongTienHang: result.output.TongTienHang,
        giamGia: result.output.GiamGia,
        soTienThanhToan: result.output.SoTienThanhToan,
        soDiem,
        hoaDon: hdRow,
        goiDaMua: goiRow,
        message:
          `Đã tạo hóa đơn #${maHD} cho hội viên #${hdRow?.MaHV ?? '?'} (${hdRow?.HoTenHV ?? ''})` +
          ` và kích hoạt gói ${goiRow?.TenGoi ?? '#' + (goiRow?.MaGoiDM ?? '?')}` +
          (soDiem ? `, cộng ${soDiem} điểm.` : '.'),
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // =====================================================================
  // DM-03 (KB-03, KT-04): Ghi điểm thưởng và xét nâng hạng
  // =====================================================================

  // GET /api/m2/hoa-don-chua-ghi-diem
  // Gợi ý các hóa đơn đã có hội viên nhưng chưa có bản ghi LichSuDiem.
  router.get('/hoa-don-chua-ghi-diem', async (_req, res) => {
    try {
      const pool = await getPool();
      const r = await pool.request().query(`
        SELECT TOP (15)
               hd.MaHD,
               hd.MaHV,
               hv.HoTenHV,
               hd.MaCN,
               CONVERT(VARCHAR(10), hd.NgayLap, 23) AS NgayLap,
               (SELECT SUM(CAST(c.SoLuong AS DECIMAL(18,0)) * c.DonGia)
                FROM dbo.ChiTietHoaDon AS c
                WHERE c.MaHD = hd.MaHD) AS TongTienHang
        FROM dbo.HoaDon AS hd
        JOIN dbo.HoiVien AS hv ON hv.MaHV = hd.MaHV
        WHERE NOT EXISTS (SELECT 1 FROM dbo.LichSuDiem AS d WHERE d.MaHD = hd.MaHD)
        ORDER BY hd.MaHD DESC;
      `);
      res.json({ ok: true, rows: r.recordset });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // POST /api/m2/ghi-diem-xet-hang
  // Gọi dbo.usp_Loyalty_GhiDiem trong transaction (proc con → phải có @@TRANCOUNT > 0).
  // Input: maHD, maHV, tongTienHang, ngayLap, now? (ISO datetime; NULL → SYSDATETIME()).
  // Output: soDiem, hangMoi (NULL nếu không đổi hạng), trạng thái hội viên sau khi ghi.
  router.post('/ghi-diem-xet-hang', async (req, res) => {
    try {
      const maHD = asInt(req.body?.maHD, 'maHD');
      const maHV = asInt(req.body?.maHV, 'maHV');
      const tongTienHang = asMoney(req.body?.tongTienHang, 'tongTienHang');
      const ngayLap = asDateStr(req.body?.ngayLap, 'ngayLap');
      const now = asDateTime2(req.body?.now, 'now');

      const pool = await getPool();
      const check = await pool
        .request()
        .input('MaHD', sql.Int, maHD)
        .query(`
          SELECT hd.MaHD, hd.MaHV,
                 (SELECT COUNT(*) FROM dbo.LichSuDiem AS d WHERE d.MaHD = hd.MaHD) AS DaGhiDiem
          FROM dbo.HoaDon AS hd
          WHERE hd.MaHD = @MaHD;
        `);
      const hd = check.recordset[0];
      if (!hd) throw new Error(`Hóa đơn #${maHD} không tồn tại.`);
      if (hd.MaHV === null || hd.MaHV === undefined) {
        throw new Error(`Hóa đơn #${maHD} không gắn hội viên nên không thể ghi điểm.`);
      }
      if (Number(hd.MaHV) !== maHV) {
        throw new Error(`Hóa đơn #${maHD} thuộc hội viên #${hd.MaHV}, không phải #${maHV}.`);
      }
      if (Number(hd.DaGhiDiem) > 0) {
        throw new Error(`Hóa đơn #${maHD} đã được ghi điểm trước đó.`);
      }

      const result = await withTransaction(async (request) =>
        request
          .input('MaHD', sql.Int, maHD)
          .input('MaHV', sql.Int, maHV)
          .input('TongTienHang', sql.Decimal(18, 0), tongTienHang)
          .input('NgayLap', sql.Date, ngayLap)
          .input('Now', sql.DateTime2(3), now)
          .output('SoDiem', sql.Int)
          .output('HangMoi', sql.Int)
          .execute('dbo.usp_Loyalty_GhiDiem'),
      );

      const soDiem = result.output.SoDiem ?? 0;
      const hangMoi = result.output.HangMoi ?? null;

      const hv = await pool
        .request()
        .input('MaHV', sql.Int, maHV)
        .query(`
          SELECT hv.MaHV,
                 hv.HoTenHV,
                 hv.DiemTichLuy,
                 ht.MaHang AS MaHangHienTai,
                 ht.TenHang AS HangHienTai
          FROM dbo.HoiVien AS hv
          OUTER APPLY (
            SELECT TOP (1) h.MaHang, h.TenHang
            FROM dbo.LichSuHang AS l
            JOIN dbo.HangThanhVien AS h ON h.MaHang = l.MaHang
            WHERE l.MaHV = hv.MaHV
            ORDER BY l.ThoiDiemHieuLuc DESC
          ) AS ht
          WHERE hv.MaHV = @MaHV;
        `);
      const lichSuHang = await pool
        .request()
        .input('MaHV', sql.Int, maHV)
        .query(`
          SELECT TOP (5)
                 CONVERT(VARCHAR(19), l.ThoiDiemHieuLuc, 120) AS ThoiDiemHieuLuc,
                 h.TenHang
          FROM dbo.LichSuHang AS l
          JOIN dbo.HangThanhVien AS h ON h.MaHang = l.MaHang
          WHERE l.MaHV = @MaHV
          ORDER BY l.ThoiDiemHieuLuc DESC;
        `);

      let tenHangMoi = null;
      if (hangMoi !== null) {
        const rank = await pool
          .request()
          .input('MaHang', sql.Int, hangMoi)
          .query('SELECT TenHang FROM dbo.HangThanhVien WHERE MaHang = @MaHang;');
        tenHangMoi = rank.recordset[0]?.TenHang ?? null;
      }

      let message;
      if (soDiem <= 0) {
        message = `Hóa đơn #${maHD} có tổng tiền hàng dưới 100.000đ nên không phát sinh điểm.`;
      } else {
        message = `Đã ghi ${soDiem} điểm cho hội viên #${maHV} (${hv.recordset[0]?.HoTenHV ?? ''}) từ hóa đơn #${maHD}.`;
        if (hangMoi !== null) {
          message += ` Nâng hạng mới: ${tenHangMoi ?? '#' + hangMoi}.`;
        }
      }

      res.json({
        ok: true,
        maHD,
        maHV,
        soDiem,
        hangMoi,
        tenHangMoi,
        hoiVien: hv.recordset[0] || null,
        lichSuHang: lichSuHang.recordset,
        message,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // =====================================================================
  // DM-04 (KB-04, KT-01 phần cổng): Kiểm tra quyền vào cổng
  // Dùng dbo.fn_CoGoiHieuLuc(@MaHV, @HomNay) trả 1 = có gói còn hiệu lực, 0 = không.
  // =====================================================================

  // GET /api/m2/kiem-tra-quyen-vao-cong?maHV=&ngay=
  // Input: maHV (bắt buộc), ngay? (YYYY-MM-DD; NULL → ngày hệ thống của SQL).
  router.get('/kiem-tra-quyen-vao-cong', async (req, res) => {
    try {
      const maHV = asInt(req.query.maHV, 'maHV');
      const ngay = req.query.ngay ? asDateStr(req.query.ngay, 'ngay') : null;
      const pool = await getPool();

      const check = await pool
        .request()
        .input('MaHV', sql.Int, maHV)
        .input('Ngay', sql.Date, ngay)
        .query(`
          SELECT dbo.fn_CoGoiHieuLuc(@MaHV, ISNULL(@Ngay, CAST(SYSDATETIME() AS DATE))) AS DuocVao,
                 CONVERT(VARCHAR(10), ISNULL(@Ngay, CAST(SYSDATETIME() AS DATE)), 23) AS NgayKiemTra,
                 hv.HoTenHV
          FROM (SELECT 1 AS x) AS t
          LEFT JOIN dbo.HoiVien AS hv ON hv.MaHV = @MaHV;
        `);
      const row = check.recordset[0] || {};
      const duocVao = Boolean(row.DuocVao);

      const goi = await pool
        .request()
        .input('MaHV', sql.Int, maHV)
        .input('Ngay', sql.Date, ngay)
        .query(`
          SELECT g.MaGoiDM,
                 gd.TenGoi,
                 CONVERT(VARCHAR(10), g.NgayBatDau, 23) AS NgayBatDau,
                 CONVERT(VARCHAR(10), g.NgayHetHan, 23) AS NgayHetHan,
                 g.TrangThai
          FROM dbo.GoiDaMua AS g
          JOIN dbo.GoiDichVu AS gd ON gd.MaGoi = g.MaGoi
          WHERE g.MaHV = @MaHV
            AND g.TrangThai = N'Còn hiệu lực'
            AND g.NgayHetHan >= ISNULL(@Ngay, CAST(SYSDATETIME() AS DATE))
          ORDER BY g.NgayHetHan;
        `);

      const hoTenHV = row.HoTenHV ?? null;
      const message = hoTenHV === null
        ? `Không tìm thấy hội viên #${maHV} — ĐÓNG cổng.`
        : duocVao
          ? `MỞ cổng — hội viên #${maHV} (${hoTenHV}) có gói còn hiệu lực.`
          : `ĐÓNG cổng — hội viên #${maHV} (${hoTenHV}) không có gói còn hiệu lực.`;

      res.json({
        ok: true,
        maHV,
        hoTenHV,
        ngay: row.NgayKiemTra ?? ngay,
        duocVao,
        coGoiHieuLuc: duocVao ? 1 : 0,
        goiConHieuLuc: goi.recordset,
        message,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  router.use((_req, res) => {
    sendErr(res, new Error('Endpoint /api/m2 không tồn tại. Xem /api/m2/_info.'), 501);
  });
  return router;
};
