#!/usr/bin/env python3
"""Menjalankan skema aplikasi pada SQLite asli dan memastikan aturannya berlaku.

Pakai: dart run tool/dump_sql.dart | python3 tool/verify_schema.py
"""
import json
import sqlite3
import sys

data = json.load(sys.stdin)
db = sqlite3.connect(":memory:")
db.execute("PRAGMA foreign_keys = ON")
for statement in data.pop("statements"):
    db.execute(statement)


def insert(table, row):
    cols = ",".join(row)
    marks = ",".join("?" * len(row))
    db.execute(f"INSERT INTO {table} ({cols}) VALUES ({marks})", list(row.values()))


for table, rows in data.items():
    for row in rows:
        insert(table, row)

base = data["transactions"][0]
passed = 0


def rejected(label, action):
    global passed
    try:
        action()
    except sqlite3.DatabaseError:
        passed += 1
        return
    sys.exit(f"GAGAL: seharusnya ditolak: {label}")


def bad(**changes):
    return lambda: insert("transactions", {**base, "id": "bad", **changes})


rejected("nominal nol", bad(amount=0))
rejected("rekening tidak ada", bad(source_account_id="nope"))
rejected("pengeluaran dengan tujuan", bad(destination_account_id="acc_bri"))
rejected("transfer ke rekening sama",
         bad(type="transfer", category_id=None, destination_account_id="acc_cash"))
rejected("transfer berkategori",
         bad(type="transfer", destination_account_id="acc_bri"))
rejected("hapus permanen", lambda: db.execute("DELETE FROM transactions"))
rejected("hapus rekening terpakai",
         lambda: db.execute("DELETE FROM accounts WHERE id='acc_cash'"))
insert("audit_logs", {"id": "a1", "entity_type": "transaction", "entity_id": "t1",
                      "action": "create", "created_at": "2026-12-29T00:00:00Z"})
rejected("ubah audit", lambda: db.execute("UPDATE audit_logs SET action='delete'"))
rejected("hapus audit", lambda: db.execute("DELETE FROM audit_logs"))

insert("transactions", {**base, "id": "t2", "type": "transfer", "category_id": None,
                        "destination_account_id": "acc_bri"})
tables = db.execute("SELECT count(*) FROM sqlite_master WHERE type='table'").fetchone()[0]
print(f"Skema OK: {tables} tabel, {passed} aturan penolakan terbukti, SQLite {sqlite3.sqlite_version}")
