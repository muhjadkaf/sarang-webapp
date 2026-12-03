import test from 'node:test';
import assert from 'node:assert/strict';

import {
  createTheaterSession,
  getTheaterSession,
  getCurrentTheaterSession,
  updateTheaterSession,
  endTheaterSession,
  pushTheaterProduct,
  currentSession,
} from './worker.js';

class MockDB {
  constructor() {
    this.sessions = new Map();
    this.pushes = [];
    this.authSessions = new Map();
  }
  prepare(sql) {
    const db = this;
    const exec = async (args) => {
      if (sql.includes('INSERT INTO theater_sessions')) {
        db.sessions.set(args[0], {
          id: args[0], channel: args[1], name: args[2], brand: args[3],
          state: args[4], host_status: args[5], tiktok_username: args[6],
          gift_count: args[7], diamond_count: args[8], odoo_id: null,
          started_at: args[9], ended_at: null, created_at: args[10], updated_at: args[11],
          current_product_id: null, current_product_name: null, current_product_detail: null,
        });
      } else if (sql.includes('UPDATE theater_sessions SET odoo_id')) {
        const row = db.sessions.get(args[1]);
        if (row) row.odoo_id = args[0];
      } else if (sql.includes('UPDATE theater_sessions SET channel=?')) {
        const row = db.sessions.get(args[14]);
        if (row) {
          row.channel = args[0]; row.name = args[1]; row.brand = args[2];
          row.state = args[3]; row.host_status = args[4];
          row.current_product_id = args[5]; row.current_product_name = args[6];
          row.current_product_detail = args[7]; row.tiktok_username = args[8];
          row.gift_count = args[9]; row.diamond_count = args[10];
          row.started_at = args[11]; row.ended_at = args[12]; row.updated_at = args[13];
        }
      } else if (sql.includes('DELETE FROM sessions WHERE token = ?')) {
        db.authSessions.delete(args[0]);
      } else if (sql.includes('INSERT INTO theater_product_pushes')) {
        db.pushes.push({ session_id: args[0], product_id: args[1], product_name: args[2], payload: args[3], pushed_at: args[4] });
      }
      return { success: true };
    };
    const first = async (args) => {
      if (sql.includes('SELECT value FROM settings')) return null;
      if (sql.includes('WHERE id = ?')) return db.sessions.get(args[0]) || null;
      if (sql.includes('SELECT * FROM sessions WHERE token = ?')) return db.authSessions.get(args[0]) || null;
      if (sql.includes("state IN ('draft','live')")) {
        const rows = [...db.sessions.values()].filter(r => r.channel === args[0] && (r.state === 'draft' || r.state === 'live'));
        rows.sort((a, b) => b.updated_at - a.updated_at);
        return rows[0] || null;
      }
      if (sql.includes('ORDER BY updated_at DESC LIMIT 1')) {
        const rows = [...db.sessions.values()].filter(r => r.channel === args[0]);
        rows.sort((a, b) => b.updated_at - a.updated_at);
        return rows[0] || null;
      }
      return null;
    };
    const stmt = {
      _args: [],
      bind(...args) { const b = Object.create(stmt); b._args = args; return b; },
      async run() { return exec(this._args || []); },
      async first() { return first(this._args || []); },
      async all() { return { results: [...db.sessions.values()] }; },
    };
    return stmt;
  }
  async batch(stmts) { for (const s of stmts) await s.run(); }
}

test('theater session lifecycle and product push', async () => {
  const env = { DB: new MockDB(), SARANG_ODOO_URL: '' };
  const created = await createTheaterSession(env, { channel: 'live', name: 'Parfum LIVE', state: 'draft' });
  assert.ok(created.id);
  assert.equal(created.state, 'draft');

  const current = await getCurrentTheaterSession(env, 'live');
  assert.equal(current.id, created.id);

  const fetched = await getTheaterSession(env, created.id);
  assert.equal(fetched.id, created.id);

  const pushed = await pushTheaterProduct(env, created.id, { id: 42, name: 'Marbella EDP', price: 250000, description: 'floral' });
  assert.equal(pushed.session.currentProduct.name, 'Marbella EDP');
  assert.equal(pushed.session.state, 'live');

  const updated = await updateTheaterSession(env, created.id, { hostStatus: 'online', giftCount: 2, diamondCount: 5 });
  assert.equal(updated.hostStatus, 'online');
  assert.equal(updated.giftCount, 2);

  const ended = await endTheaterSession(env, created.id);
  assert.equal(ended.state, 'ended');
  assert.equal(ended.hostStatus, 'offline');
});

test('host auth session validation', async () => {
  const env = { DB: new MockDB() };
  const db = env.DB;
  const future = Date.now() + 60_000;
  db.authSessions.set('valid-token', { token: 'valid-token', expires_at: future });
  db.authSessions.set('expired-token', { token: 'expired-token', expires_at: Date.now() - 1000 });

  const validReq = { headers: { get: (name) => (name.toLowerCase() === 'authorization' ? 'Bearer valid-token' : null) } };
  const valid = await currentSession(validReq, env);
  assert.equal(valid.token, 'valid-token');

  const expiredReq = { headers: { get: (name) => (name.toLowerCase() === 'authorization' ? 'Bearer expired-token' : null) } };
  const expired = await currentSession(expiredReq, env);
  assert.equal(expired, null);
  assert.equal(db.authSessions.has('expired-token'), false);

  const missingReq = { headers: { get: () => null } };
  const missing = await currentSession(missingReq, env);
  assert.equal(missing, null);
});
