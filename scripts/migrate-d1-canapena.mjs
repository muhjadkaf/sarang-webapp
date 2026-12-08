#!/usr/bin/env node
/**
 * Ekspor cermin D1 dari situs Canapena lama (Freebuff Sites) lalu impor ke
 * deployment Cloudflare sendiri. Memakai endpoint yang sudah ada di Worker:
 * `POST /api/auth/login`, `GET /api/state`, `GET /api/records`,
 * `POST /api/records`.
 *
 * Password TIDAK pernah lewat argumen baris perintah; isi lewat env:
 *   CANAPENA_PASSWORD=... node scripts/migrate-d1-canapena.mjs export \
 *     --base https://canapena-9d1d9m.freebuff.site \
 *     --identifier admin --out backup-canapena.json
 *
 *   CANAPENA_PASSWORD=... node scripts/migrate-d1-canapena.mjs import \
 *     --base https://canapena.lokal.or.id \
 *     --identifier admin --in backup-canapena.json
 *
 * Catatan:
 * - `settings` tidak ikut diekspor (kredensial Odoo dikelola lewat secret
 *   Worker, bukan lewat catatan aplikasi).
 * - Id catatan dipertahankan supaya rujukan seperti `owner_sub` pada e-wallet
 *   tetap konsisten.
 * - Catatan lebih dari 48 KB ditolak server; skrip melaporkannya di akhir.
 */
import { readFile, writeFile } from 'node:fs/promises';

function parseArgs(argv) {
  const out = {};
  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    if (!arg.startsWith('--')) continue;
    const key = arg.slice(2);
    const next = argv[i + 1];
    if (next && !next.startsWith('--')) {
      out[key] = next;
      i += 1;
    } else {
      out[key] = 'true';
    }
  }
  return out;
}

function required(args, name) {
  const value = String(args[name] || '').trim();
  if (!value) {
    console.error(`Opsi --${name} wajib diisi.`);
    process.exit(2);
  }
  return value.replace(/\/+$/, '');
}

async function login(base, identifier, password) {
  const response = await fetch(`${base}/api/auth/login`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ identifier, password }),
  });
  const body = await response.json().catch(() => ({}));
  if (!response.ok || !body.token) {
    throw new Error(`Login gagal (HTTP ${response.status}): ${body.detail || body.title || 'tanpa pesan'}`);
  }
  return body.token;
}

async function apiJson(url, token) {
  const response = await fetch(url, { headers: { authorization: `Bearer ${token}`, accept: 'application/json' } });
  const text = await response.text();
  let body = {};
  try {
    body = text ? JSON.parse(text) : {};
  } catch {
    body = { raw: text.slice(0, 300) };
  }
  if (!response.ok) throw new Error(`GET ${url} -> HTTP ${response.status}: ${body.detail || body.title || ''}`);
  return body;
}

async function exportAll({ base, identifier, password, out }) {
  const token = await login(base, identifier, password);
  const state = await apiJson(`${base}/api/state`, token);
  const collections = Object.keys(state.counts || {});
  const dump = { exported_at: new Date().toISOString(), source: base, counts: {}, records: [] };

  for (const collection of collections) {
    const body = await apiJson(`${base}/api/records?collection=${encodeURIComponent(collection)}`, token);
    const items = Array.isArray(body.items) ? body.items : [];
    dump.counts[collection] = items.length;
    for (const item of items) {
      dump.records.push({ id: item.id, collection, data: item.data });
    }
    console.log(`${collection}: ${items.length} catatan`);
  }

  await writeFile(out, JSON.stringify(dump, null, 2));
  console.log(`Selesai: ${dump.records.length} catatan -> ${out}`);
}

async function importAll({ base, identifier, password, file }) {
  const dump = JSON.parse(await readFile(file, 'utf8'));
  const token = await login(base, identifier, password);
  const records = Array.isArray(dump.records) ? dump.records : [];
  const failed = [];
  let imported = 0;

  for (const record of records) {
    const payload = { collection: record.collection, data: record.data };
    if (record.id) payload.id = record.id;
    const response = await fetch(`${base}/api/records`, {
      method: 'POST',
      headers: {
        authorization: `Bearer ${token}`,
        'content-type': 'application/json',
        'Idempotency-Key': `migrasi-${record.id || imported}`,
      },
      body: JSON.stringify(payload),
    });
    if (response.ok) {
      imported += 1;
      continue;
    }
    const detail = (await response.text()).slice(0, 240);
    failed.push({ id: record.id, collection: record.collection, status: response.status, detail });
  }

  console.log(`Impor selesai: ${imported} masuk, ${failed.length} gagal dari ${records.length} catatan.`);
  if (failed.length) {
    console.log(JSON.stringify(failed.slice(0, 20), null, 2));
    process.exitCode = 1;
  }
}

async function main() {
  const [mode, ...rest] = process.argv.slice(2);
  const args = parseArgs(rest);
  const base = required(args, 'base');
  const identifier = String(args.identifier || 'admin').trim();
  const password = String(process.env.CANAPENA_PASSWORD || '');
  if (!password) {
    console.error('Isi CANAPENA_PASSWORD di environment (jangan di argumen).');
    process.exit(2);
  }

  if (mode === 'export') {
    await exportAll({ base, identifier, password, out: String(args.out || 'backup-canapena.json') });
    return;
  }
  if (mode === 'import') {
    const file = String(args.in || 'backup-canapena.json');
    await importAll({ base, identifier, password, file });
    return;
  }

  console.error('Pemakaian: migrate-d1-canapena.mjs export|import --base <url> [--identifier admin] [--out|--in <file>]');
  process.exit(2);
}

main().catch((error) => {
  console.error(`Gagal: ${error.message}`);
  process.exit(1);
});
