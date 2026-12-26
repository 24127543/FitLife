const { sql, getPool } = require('../db');

function sendErr(res, err, status = 400) {
  const message = err?.originalError?.info?.message || err?.message || String(err);
  const number = err?.originalError?.info?.number;
  const state = err?.originalError?.info?.state;
  console.error('[api error]', message);
  res.status(status).json({ ok: false, error: message, number, state });
}

function asInt(value, name) {
  const n = Number(value);
  if (!Number.isInteger(n)) throw new Error(`${name} phải là số nguyên.`);
  return n;
}

function asDateStr(value, name) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    throw new Error(`${name} phải có dạng YYYY-MM-DD.`);
  }
  return value;
}

function asMoney(value, name) {
  const n = Number(value);
  if (!Number.isFinite(n) || n <= 0) throw new Error(`${name} phải là số > 0.`);
  return n;
}

module.exports = { sql, getPool, sendErr, asInt, asDateStr, asMoney };
