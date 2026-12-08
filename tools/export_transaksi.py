#!/usr/bin/env python3
"""Unduh transaksi (koleksi `bookings`) dari Firestore ke file CSV untuk Excel.

Hanya MEMBACA. Skrip ini tidak pernah menulis atau menghapus data di Firestore.

Persiapan sekali saja:
    brew install --cask google-cloud-sdk
    gcloud auth application-default login

Contoh:
    python3 tools/export_transaksi.py --dari 2026-12-01 --sampai 2026-12-31
    python3 tools/export_transaksi.py --dari 2026-12-01 --sampai 2026-12-31 \
        --status Selesai --tanpa-kontak

Tidak butuh paket tambahan: hanya pustaka bawaan Python dan token dari gcloud.
"""

import argparse
import csv
import datetime as dt
import json
import os
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

WIB = dt.timezone(dt.timedelta(hours=7), 'WIB')
HALAMAN = 500  # dokumen per permintaan

STATUS = {
    'semua': None,
    'selesai': {'Selesai'},
    'dibatalkan': {'Dibatalkan'},
    'aktif': {'Menunggu', 'Proses Pengecekan', 'Sedang Dikerjakan', 'Quality Check'},
}

# (judul kolom, fungsi pengambil nilai, termasuk data kontak?)
KOLOM = [
    ('ID Booking', lambda d: d['_id'], False),
    ('Tanggal Servis', lambda d: tanggal_wib(d.get('bookingDate')), False),
    ('Jam', lambda d: d.get('bookingTime'), False),
    ('Status', lambda d: d.get('status'), False),
    ('Layanan', lambda d: d.get('serviceName'), False),
    ('Pilihan Layanan', lambda d: d.get('serviceOption'), False),
    ('Estimasi Biaya (Rp)', lambda d: d.get('estimatedCost'), False),
    ('Kendaraan', lambda d: d.get('vehicleName'), False),
    ('Tahun', lambda d: d.get('vehicleYear'), False),
    ('Kilometer', lambda d: d.get('vehicleKm'), False),
    ('Nama Pelanggan', lambda d: d.get('userName'), True),
    ('No. HP', lambda d: d.get('userPhone'), True),
    ('Plat Nomor', lambda d: d.get('vehiclePlat'), True),
    ('Catatan', lambda d: d.get('notes'), True),
    ('Dibuat', lambda d: waktu_wib(d.get('createdAt')), False),
]


# ---------- konversi ----------

def nilai(v):
    """Ubah nilai REST Firestore ({'stringValue': ...}) jadi nilai Python."""
    if not isinstance(v, dict) or not v:
        return None
    jenis, isi = next(iter(v.items()))
    if jenis == 'integerValue':
        return int(isi)
    if jenis == 'doubleValue':
        return float(isi)
    if jenis == 'timestampValue':
        return dt.datetime.fromisoformat(isi.replace('Z', '+00:00'))
    if jenis == 'nullValue':
        return None
    if jenis in ('stringValue', 'booleanValue'):
        return isi
    return None  # peta/array tidak dipakai di laporan


def dokumen(doc):
    data = {k: nilai(v) for k, v in doc.get('fields', {}).items()}
    data['_id'] = doc['name'].rsplit('/', 1)[-1]
    return data


def tanggal_wib(t):
    return t.astimezone(WIB).strftime('%Y-%m-%d') if isinstance(t, dt.datetime) else None


def waktu_wib(t):
    return t.astimezone(WIB).strftime('%Y-%m-%d %H:%M') if isinstance(t, dt.datetime) else None


def sel(v):
    """Isi sel aman untuk Excel: angka tetap angka, teks tidak bisa jadi rumus."""
    if v is None:
        return ''
    if isinstance(v, bool):
        return 'Ya' if v else 'Tidak'
    if isinstance(v, (int, float)):
        return v
    teks = str(v).replace('\r', ' ').replace('\n', ' ')
    if teks[:1] in ('=', '+', '-', '@', '\t'):
        teks = "'" + teks
    return teks


def rentang_utc(dari, sampai):
    """Awal `dari` 00:00 WIB sampai sebelum `sampai`+1 hari 00:00 WIB, dalam UTC."""
    awal = dt.datetime.combine(dari, dt.time(), WIB)
    akhir = dt.datetime.combine(sampai + dt.timedelta(days=1), dt.time(), WIB)
    return awal.astimezone(dt.timezone.utc), akhir.astimezone(dt.timezone.utc)


def ts(t):
    return t.strftime('%Y-%m-%dT%H:%M:%SZ')


# ---------- akses Firestore (hanya baca) ----------

def proyek_default():
    rc = Path(__file__).resolve().parent.parent / '.firebaserc'
    try:
        return json.loads(rc.read_text())['projects']['default']
    except (OSError, ValueError, KeyError):
        return None


def token():
    if os.environ.get('FIRESTORE_EMULATOR_HOST'):
        return 'owner'  # emulator lokal untuk pengujian
    try:
        hasil = subprocess.run(
            ['gcloud', 'auth', 'application-default', 'print-access-token'],
            capture_output=True, text=True, timeout=60)
    except FileNotFoundError:
        sys.exit('gcloud belum terpasang. Jalankan: brew install --cask google-cloud-sdk')
    if hasil.returncode != 0 or not hasil.stdout.strip():
        sys.exit('Belum login. Jalankan: gcloud auth application-default login')
    return hasil.stdout.strip()


def ambil_bookings(proyek, awal, akhir):
    """Baca semua booking di rentang tanggal, per 500 dokumen."""
    host = os.environ.get('FIRESTORE_EMULATOR_HOST')
    dasar = f'http://{host}' if host else 'https://firestore.googleapis.com'
    root = f'projects/{proyek}/databases/(default)/documents'
    url = f'{dasar}/v1/{root}:runQuery'
    kunci = token()
    kursor = None
    while True:
        kueri = {
            'from': [{'collectionId': 'bookings'}],
            'where': {'compositeFilter': {'op': 'AND', 'filters': [
                {'fieldFilter': {'field': {'fieldPath': 'bookingDate'},
                                 'op': 'GREATER_THAN_OR_EQUAL',
                                 'value': {'timestampValue': ts(awal)}}},
                {'fieldFilter': {'field': {'fieldPath': 'bookingDate'},
                                 'op': 'LESS_THAN',
                                 'value': {'timestampValue': ts(akhir)}}},
            ]}},
            'orderBy': [{'field': {'fieldPath': 'bookingDate'}},
                        {'field': {'fieldPath': '__name__'}}],
            'limit': HALAMAN,
        }
        if kursor:
            kueri['startAt'] = {'values': kursor, 'before': False}
        req = urllib.request.Request(
            url, method='POST', data=json.dumps({'structuredQuery': kueri}).encode(),
            headers={'Authorization': f'Bearer {kunci}',
                     'Content-Type': 'application/json'})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                hasil = json.loads(r.read())
        except urllib.error.HTTPError as e:
            if e.code in (401, 403):
                sys.exit('Akses ditolak. Pastikan akun yang login punya peran '
                         f'"Cloud Datastore Viewer" di proyek {proyek}.')
            sys.exit(f'Firestore menolak permintaan (HTTP {e.code}).')
        except urllib.error.URLError as e:
            sys.exit(f'Tidak bisa terhubung ke Firestore: {e.reason}')
        docs = [h['document'] for h in hasil if 'document' in h]
        yield from docs
        if len(docs) < HALAMAN:
            return
        akhir_doc = docs[-1]
        kursor = [akhir_doc['fields']['bookingDate'],
                  {'referenceValue': akhir_doc['name']}]


# ---------- CSV ----------

def tulis_csv(path, baris, tanpa_kontak):
    kolom = [k for k in KOLOM if not (tanpa_kontak and k[2])]
    path.parent.mkdir(parents=True, exist_ok=True)
    # Hanya pemilik laptop yang bisa membaca file ini (izin 600).
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    os.chmod(path, 0o600)
    with os.fdopen(fd, 'w', encoding='utf-8-sig', newline='') as f:
        w = csv.writer(f, delimiter=';')
        w.writerow([k[0] for k in kolom])
        for d in baris:
            w.writerow([sel(k[1](d)) for k in kolom])


def tanggal(teks):
    try:
        return dt.date.fromisoformat(teks)
    except ValueError:
        raise argparse.ArgumentTypeError('format tanggal harus YYYY-MM-DD')


def main(argv=None):
    p = argparse.ArgumentParser(description='Unduh transaksi Firestore ke CSV (hanya baca).')
    p.add_argument('--dari', type=tanggal, required=True, help='tanggal servis awal, YYYY-MM-DD')
    p.add_argument('--sampai', type=tanggal, required=True, help='tanggal servis akhir, YYYY-MM-DD')
    p.add_argument('--status', type=str.lower, choices=STATUS, default='semua')
    p.add_argument('--tanpa-kontak', action='store_true',
                   help='tanpa nama, no. HP, plat, dan catatan (untuk laporan keuangan)')
    p.add_argument('--proyek', default=proyek_default())
    p.add_argument('--keluar', type=Path, help='lokasi file CSV (bawaan: folder Downloads)')
    a = p.parse_args(argv)

    if a.sampai < a.dari:
        p.error('--sampai tidak boleh sebelum --dari')
    if not a.proyek:
        p.error('nama proyek tidak ditemukan; isi --proyek')

    awal, akhir = rentang_utc(a.dari, a.sampai)
    pilihan = STATUS[a.status]
    baris = [d for d in map(dokumen, ambil_bookings(a.proyek, awal, akhir))
             if pilihan is None or d.get('status') in pilihan]

    keluar = a.keluar or Path.home() / 'Downloads' / f'transaksi_{a.dari}_{a.sampai}.csv'
    tulis_csv(keluar, baris, a.tanpa_kontak)

    omzet = sum(d.get('estimatedCost') or 0 for d in baris
                if d.get('status') == 'Selesai')
    print(f'Proyek: {a.proyek}')
    print(f'{len(baris):,} transaksi ({a.status})'.replace(',', '.'))
    print(f'Omzet servis Selesai: Rp {omzet:,.0f}'.replace(',', '.'))
    print(f'Disimpan: {keluar}')
    print('Ingat: file ini berisi data pelanggan. Hapus setelah dipakai, jangan dibagikan.'
          if not a.tanpa_kontak else 'File tanpa data kontak pelanggan.')


if __name__ == '__main__':
    main()
