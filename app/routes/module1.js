const express = require("express");
const {
  sql,
  getPool,
  sendErr,
  asInt,
  asDateStr,
  asMoney,
} = require("./_utils");

module.exports = function module1Routes({ getBookingTable }) {
  const router = express.Router();
  const bookingTable = () => getBookingTable();

  // DM-09 (KB-08/V5, KT-06): tra cứu CN công tác của NV/HLV tại ngày D
  router.get("/lich-su-cong-tac", async (req, res) => {
    try {
      const maNV = asInt(req.query.maNV, "MaNV");
      const ngay = asDateStr(req.query.ngay, "ngay");
      const pool = await getPool();

      const maCN = await pool
        .request()
        .input("MaNV", sql.Int, maNV)
        .input("NgayD", sql.Date, ngay)
        .query(
          "SELECT dbo.fn_XacDinhChiNhanhTaiNgay(@MaNV, @NgayD) AS MaCNTaiNgay;",
        );

      const ls = await pool.request().input("MaNV", sql.Int, maNV).query(`
          SELECT ls.MaNV, nv.HoTen, ls.MaCN, cn.TenCN, ls.NgayBatDau, ls.NgayKetThuc,
                 CASE WHEN ls.NgayKetThuc IS NULL THEN N'Đang mở' ELSE N'Đã đóng' END AS TinhTrang
          FROM dbo.LichSuCongTac ls
          JOIN dbo.NhanVien nv ON nv.MaNV = ls.MaNV
          JOIN dbo.ChiNhanh cn ON cn.MaCN = ls.MaCN
          WHERE ls.MaNV = @MaNV
          ORDER BY ls.NgayBatDau DESC;
        `);

      res.json({
        ok: true,
        maNV,
        ngay,
        maCNTaiNgay: maCN.recordset[0]?.MaCNTaiNgay ?? null,
        lichSu: ls.recordset,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // DM-10 (KB-08/V5, KT-06): điều chuyển nhân viên
  router.post("/dieu-chuyen", async (req, res) => {
    try {
      const maNV = asInt(req.body.maNV, "MaNV");
      const maCNMoi = asInt(req.body.maCNMoi, "MaCNMoi");
      const ngayHieuLuc = asDateStr(req.body.ngayHieuLuc, "ngayHieuLuc");
      const pool = await getPool();

      const transfer = await pool
        .request()
        .input("MaNV", sql.Int, maNV)
        .input("MaCNMoi", sql.Int, maCNMoi)
        .input("NgayApDung", sql.Date, ngayHieuLuc)
        .output("DaThayDoi", sql.Bit)
        .execute("dbo.sp_DieuChuyenNhanVien");

      const after = await pool.request().input("MaNV", sql.Int, maNV)
        .query(`SELECT TOP 5 ls.MaNV, ls.MaCN, ls.NgayBatDau, ls.NgayKetThuc
                FROM dbo.LichSuCongTac ls WHERE ls.MaNV = @MaNV ORDER BY ls.NgayBatDau DESC;`);

      const changed = Boolean(transfer.output.DaThayDoi);
      const [year, month, day] = ngayHieuLuc.split("-");
      const ngayHienThi = `${day}/${month}/${year}`;
      res.json({
        ok: true,
        message: changed
          ? `Đã chuyển nhân viên số ${maNV} sang chi nhánh số ${maCNMoi} từ ngày ${ngayHienThi}.`
          : `Nhân viên số ${maNV} đã làm việc tại chi nhánh số ${maCNMoi}; không cần thay đổi.`,
        changed,
        lichSuSau: after.recordset,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // Phụ trợ M1/V5 (không thuộc DM-09..13): thêm mức hoa hồng mới (minh họa trigger append-only)
  router.post("/muc-hoa-hong", async (req, res) => {
    try {
      const soTien = asMoney(req.body.soTienMotBuoi, "soTienMotBuoi");
      const ngayApDung = asDateStr(req.body.ngayApDung, "ngayApDung");
      const pool = await getPool();
      await pool
        .request()
        .input("NgayApDung", sql.Date, ngayApDung)
        .input("SoTien", sql.Decimal(18, 0), soTien)
        .query(
          "INSERT INTO dbo.MucHoaHongPT (NgayApDung, SoTien) VALUES (@NgayApDung, @SoTien);",
        );
      res.json({
        ok: true,
        message: `Đã thêm mức hoa hồng ${soTien.toLocaleString("vi-VN")} đồng mỗi buổi, áp dụng từ ${ngayApDung}.`,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // Phụ trợ M1/V5: demo UPDATE bị TRG_MucHoaHongPT_AppendOnly chặn
  router.post("/muc-hoa-hong/demo-update", async (req, res) => {
    try {
      const ngayApDung = asDateStr(req.body.ngayApDung, "ngayApDung");
      const soTienMoi = asMoney(req.body.soTienMoi, "soTienMoi");
      const pool = await getPool();
      await pool
        .request()
        .input("NgayApDung", sql.Date, ngayApDung)
        .input("SoTienMoi", sql.Decimal(18, 0), soTienMoi)
        .query(
          "UPDATE dbo.MucHoaHongPT SET SoTien = @SoTienMoi WHERE NgayApDung = @NgayApDung;",
        );
      res.json({
        ok: true,
        message:
          "Mức tiền đã được sửa. Đây không phải kết quả mong đợi; hãy báo người quản lý.",
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // Phụ trợ M1/V5: demo DELETE bị TRG_MucHoaHongPT_AppendOnly chặn
  router.post("/muc-hoa-hong/demo-delete", async (req, res) => {
    try {
      const ngayApDung = asDateStr(req.body.ngayApDung, "ngayApDung");
      const pool = await getPool();
      await pool
        .request()
        .input("NgayApDung", sql.Date, ngayApDung)
        .query("DELETE FROM dbo.MucHoaHongPT WHERE NgayApDung = @NgayApDung;");
      res.json({
        ok: true,
        message:
          "Mức tiền đã bị xóa. Đây không phải kết quả mong đợi; hãy báo người quản lý.",
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // DM-11 (KB-09/V5, KT-06): tính hoa hồng PT theo kỳ
  router.post("/tinh-hoa-hong", async (req, res) => {
    try {
      const thang = asInt(req.body.thang, "thang");
      const nam = asInt(req.body.nam, "nam");
      const pool = await getPool();
      await pool
        .request()
        .input("Thang", sql.TinyInt, thang)
        .input("Nam", sql.SmallInt, nam)
        .execute("dbo.sp_TinhHoaHongPT");
      res.json({ ok: true, message: `Đã tính hoa hồng tháng ${thang}/${nam}.` });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // DM-13 (KB-09/V5, KT-06): chốt kỳ hoa hồng
  router.post("/chot-ky", async (req, res) => {
    try {
      const thang = asInt(req.body.thang, "thang");
      const nam = asInt(req.body.nam, "nam");
      const pool = await getPool();
      await pool
        .request()
        .input("Thang", sql.TinyInt, thang)
        .input("Nam", sql.SmallInt, nam)
        .execute("dbo.sp_ChotKyHoaHong");
      res.json({ ok: true, message: `Đã xác nhận hoa hồng tháng ${thang}/${nam}.` });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // Hỗ trợ xem kết quả hoa hồng kỳ (phục vụ DM-11/12/13, KT-06)
  router.get("/hoa-hong", async (req, res) => {
    try {
      const thang = asInt(req.query.thang, "thang");
      const nam = asInt(req.query.nam, "nam");
      const pool = await getPool();

      const ky = await pool
        .request()
        .input("Thang", sql.TinyInt, thang)
        .input("Nam", sql.SmallInt, nam)
        .query(
          "SELECT Thang, Nam, TrangThai, NgayApDung FROM dbo.KyHoaHong WHERE Thang=@Thang AND Nam=@Nam;",
        );

      const rows = await pool
        .request()
        .input("Thang", sql.TinyInt, thang)
        .input("Nam", sql.SmallInt, nam).query(`
        SELECT hh.MaNV, nv.HoTen, hh.MaCN, cn.TenCN, hh.Thang, hh.Nam, hh.SoBuoi,
               m.SoTien AS SoTienMotBuoi,
               CAST(hh.SoBuoi AS DECIMAL(18,0)) * m.SoTien AS TongHoaHong
        FROM dbo.HoaHongPT hh
        JOIN dbo.HLV hlv ON hlv.MaNV = hh.MaNV
        JOIN dbo.NhanVien nv ON nv.MaNV = hlv.MaNV
        JOIN dbo.ChiNhanh cn ON cn.MaCN = hh.MaCN
        JOIN dbo.KyHoaHong ky ON ky.Thang = hh.Thang AND ky.Nam = hh.Nam
        JOIN dbo.MucHoaHongPT m ON m.NgayApDung = ky.NgayApDung
        WHERE hh.Thang = @Thang AND hh.Nam = @Nam
        ORDER BY hh.MaNV, hh.MaCN;`);

      const summary = await pool
        .request()
        .input("Thang", sql.TinyInt, thang)
        .input("Nam", sql.SmallInt, nam).query(`
        SELECT COUNT(*) AS SoDong,
               COALESCE(SUM(hh.SoBuoi), 0) AS TongSoBuoi,
               COALESCE(SUM(CAST(hh.SoBuoi AS DECIMAL(18,0)) * m.SoTien), 0) AS TongTien
        FROM dbo.HoaHongPT hh
        JOIN dbo.KyHoaHong ky ON ky.Thang = hh.Thang AND ky.Nam = hh.Nam
        JOIN dbo.MucHoaHongPT m ON m.NgayApDung = ky.NgayApDung
        WHERE hh.Thang = @Thang AND hh.Nam = @Nam;`);

      res.json({
        ok: true,
        ky: ky.recordset[0] || null,
        summary: summary.recordset[0],
        rows: rows.recordset,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // DM-12 (KB-09/V5, KT-06): xóa kết quả hoa hồng kỳ chưa chốt
  router.delete("/hoa-hong", async (req, res) => {
    try {
      const thang = asInt(req.query.thang ?? req.body?.thang, "thang");
      const nam = asInt(req.query.nam ?? req.body?.nam, "nam");
      const pool = await getPool();
      const r = await pool
        .request()
        .input("Thang", sql.TinyInt, thang)
        .input("Nam", sql.SmallInt, nam)
        .query(
          "DELETE FROM dbo.HoaHongPT WHERE Thang=@Thang AND Nam=@Nam; SELECT @@ROWCOUNT AS deletedCount;",
        );
      const deleted =
        r.recordsets?.[1]?.[0]?.deletedCount ??
        r.recordset?.[0]?.deletedCount ??
        0;
      res.json({
        ok: true,
        message: `Đã xóa ${deleted} kết quả hoa hồng của tháng ${thang}/${nam}.`,
        deletedCount: deleted,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // KT-06 (hỗ trợ KB-08/09, liên quan DM-09/DM-11; không phải DM riêng): đối soát CN tại ngày dạy
  function buildKT06Query(mode) {
    const bt = bookingTable();
    if (mode === "baseline") {
      return `
        SELECT lh.MaHLV, lh.MaCN, COUNT(*) AS SoBuoi
        FROM dbo.${bt} AS lh
        WHERE lh.TrangThai = N'Đã hoàn thành'
          AND lh.ThoiGianBatDau >= @Tu
          AND lh.ThoiGianBatDau <  @Den
        GROUP BY lh.MaHLV, lh.MaCN
        ORDER BY lh.MaHLV, lh.MaCN;`;
    }

    return `
      ;WITH TheoNgay AS (
        SELECT lh.MaHLV,
               CAST(lh.ThoiGianBatDau AS DATE) AS NgayDay,
               COUNT(*) AS SoBuoiNgay
        FROM dbo.${bt} AS lh
        WHERE lh.TrangThai = N'Đã hoàn thành'
          AND lh.ThoiGianBatDau >= @Tu
          AND lh.ThoiGianBatDau <  @Den
        GROUP BY lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE)
      )
      SELECT t.MaHLV, c.MaCN, SUM(t.SoBuoiNgay) AS SoBuoi
      FROM TheoNgay AS t
      JOIN dbo.LichSuCongTac AS c
        ON c.MaNV = t.MaHLV
       AND c.NgayBatDau <= t.NgayDay
       AND (c.NgayKetThuc IS NULL OR c.NgayKetThuc >= t.NgayDay)
      GROUP BY t.MaHLV, c.MaCN
      ORDER BY t.MaHLV, c.MaCN;`;
  }

  router.get("/kt06/baseline", async (req, res) => {
    try {
      const tu = asDateStr(req.query.tu || "2026-06-01", "tu");
      const den = asDateStr(req.query.den || "2026-07-01", "den");
      const pool = await getPool();
      const r = await pool
        .request()
        .input("Tu", sql.Date, tu)
        .input("Den", sql.Date, den)
        .query(buildKT06Query("baseline"));
      res.json({
        ok: true,
        mode: "baseline",
        tu,
        den,
        bookingTable: bookingTable(),
        rowCount: r.recordset.length,
        rows: r.recordset,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  router.get("/kt06/optimized", async (req, res) => {
    try {
      const tu = asDateStr(req.query.tu || "2026-06-01", "tu");
      const den = asDateStr(req.query.den || "2026-07-01", "den");
      const pool = await getPool();
      const r = await pool
        .request()
        .input("Tu", sql.Date, tu)
        .input("Den", sql.Date, den)
        .query(buildKT06Query("optimized"));
      res.json({
        ok: true,
        mode: "optimized",
        tu,
        den,
        bookingTable: bookingTable(),
        rowCount: r.recordset.length,
        rows: r.recordset,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  router.get("/kt06/compare", async (req, res) => {
    try {
      const tu = asDateStr(req.query.tu || "2026-06-01", "tu");
      const den = asDateStr(req.query.den || "2026-07-01", "den");
      const thang = asInt(req.query.thang || "6", "thang");
      const nam = asInt(req.query.nam || "2026", "nam");
      const pool = await getPool();

      const [baseline, optimized, hoahong] = await Promise.all([
        pool
          .request()
          .input("Tu", sql.Date, tu)
          .input("Den", sql.Date, den)
          .query(buildKT06Query("baseline")),
        pool
          .request()
          .input("Tu", sql.Date, tu)
          .input("Den", sql.Date, den)
          .query(buildKT06Query("optimized")),
        pool
          .request()
          .input("Thang", sql.TinyInt, thang)
          .input("Nam", sql.SmallInt, nam)
          .query(
            "SELECT MaNV AS MaHLV, MaCN, SoBuoi FROM dbo.HoaHongPT WHERE Thang=@Thang AND Nam=@Nam ORDER BY MaNV, MaCN;",
          ),
      ]);

      const key = (r) => `${r.MaHLV}|${r.MaCN}|${r.SoBuoi}`;
      const baseKeys = new Set(baseline.recordset.map(key));
      const optKeys = new Set(optimized.recordset.map(key));
      const hhKeys = new Set(hoahong.recordset.map(key));
      const diff = (a, b) => ({
        onlyInA: [...a].filter((x) => !b.has(x)),
        onlyInB: [...b].filter((x) => !a.has(x)),
      });
      const baseVsOpt = diff(baseKeys, optKeys);
      const optVsHH = diff(optKeys, hhKeys);

      res.json({
        ok: true,
        tu,
        den,
        thang,
        nam,
        bookingTable: bookingTable(),
        baseline: {
          rowCount: baseline.recordset.length,
          rows: baseline.recordset,
        },
        optimized: {
          rowCount: optimized.recordset.length,
          rows: optimized.recordset,
        },
        hoaHong: {
          rowCount: hoahong.recordset.length,
          rows: hoahong.recordset,
        },
        compare: {
          baselineVsOptimized: baseVsOpt,
          optimizedVsHoaHong: optVsHH,
          soDongLech: optVsHH.onlyInA.length + optVsHH.onlyInB.length,
          hlv1: {
            baseline: baseline.recordset.filter((r) => Number(r.MaHLV) === 1),
            optimized: optimized.recordset.filter((r) => Number(r.MaHLV) === 1),
          },
        },
        measured: {
          note: "Số liệu tham khảo từ log KT-06 ngày 26/12/2026; không phải số đo của request hiện tại.",
          baseline: {
            logicalReads: [556, 556, 556],
            cpuMs: [6, 7, 6],
            elapsedMs: [7, 6, 6],
            physicalReads: [0, 0, 0],
            rows: [60, 60, 60],
          },
          optimized: {
            logicalReads: [17, 17, 17],
            cpuMs: [2, 2, 2],
            elapsedMs: [2, 1, 1],
            physicalReads: [0, 0, 0],
            rows: [61, 61, 61],
          },
        },
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  return router;
};
