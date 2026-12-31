"""Menyusun data latih sementara dari dua sumber publik.

    python siapkan_data.py <folder Trust> <data_wo.xlsx>

- Trust Auto Care (mobil): tabel TBL*.xlsx dari repositori GitHub Affanzaky06.
  Repositori ini tanpa lisensi, jadi datanya perlu izin pemilik.
- Mendeley Data 10.17632/bwyxwynbg5.1 (motor), CC BY 4.0.

Nama, alamat, nomor rangka, dan nomor polisi tidak ikut disimpan; nomor polisi
diganti kode acak. Hasilnya ada di data/ dan tidak masuk Git.
"""

import re
import sys
from pathlib import Path

import numpy as np
import pandas as pd

from fitur import kelompok, merek_model

HASIL = Path(__file__).parent / 'data' / 'dataset_sementara.csv'
MODEL_MOTOR = (r'BEAT|VARIO|PCX|SCOOPY|GENIO|SUPRA|REVO|CB ?150|CBR|CRF|ADV'
               r'|SONIC|BLADE|SPACY|FORZA|VERZA|MEGAPRO|TIGER')


def teks(kolom):
    return kolom.astype('string').str.strip()


def data_mobil(folder):
    baca = lambda nama, kolom: pd.read_excel(folder / f'{nama}.xlsx',
                                             usecols=kolom)
    servis = baca('TBLService', ['NoService', 'NoPolisi', 'KmSekarang',
                                 'TotalAkhir'])
    mobil = baca('TBLKendaraan', ['NoPolisi', 'Merek', 'Tipe', 'TahunBuat',
                                  'TahunRakit'])
    jasa = baca('TBLServiceJasaDt', ['NoService', 'NoItem'])
    item = baca('TBLItem', ['NoItem', 'NamaItem'])

    nama = item.assign(NoItem=teks(item.NoItem)).drop_duplicates('NoItem')
    nama = nama.set_index('NoItem').NamaItem.astype(str)
    jasa['nama'] = teks(jasa.NoItem).map(nama).fillna('')
    layanan = jasa.groupby(teks(jasa.NoService)).nama.agg(kelompok)

    for tabel in (servis, mobil):
        tabel['plat'] = (teks(tabel.NoPolisi).str.upper()
                         .str.replace(r'\W', '', regex=True).replace('', pd.NA))
    mobil = mobil.drop_duplicates('plat').copy()
    baku = [merek_model(None if pd.isna(a) else a, None if pd.isna(b) else b)
            for a, b in zip(mobil.Merek, mobil.Tipe)]
    mobil['merek'], mobil['model'] = zip(*baku)
    tahun = pd.to_numeric(
        mobil.TahunBuat.astype('string').str.extract(r'((?:19|20)\d\d)')[0],
        errors='coerce').fillna(pd.to_numeric(mobil.TahunRakit,
                                              errors='coerce'))
    mobil['tahun'] = tahun.where(tahun.between(1970, 2026))

    data = servis[servis.plat.notna() & (servis.TotalAkhir >= 10_000)]
    data = data.merge(mobil[['plat', 'merek', 'model', 'tahun']], on='plat')
    data['kelompok'] = teks(data.NoService).map(layanan)
    data['kilometer'] = data.KmSekarang.where(
        data.KmSekarang.between(100, 900_000))
    data = data.rename(columns={'TotalAkhir': 'biaya_akhir'})
    data['jenis_kendaraan'] = 'mobil'
    return data.dropna(subset=['merek', 'tahun', 'kilometer', 'kelompok'])


def data_motor(berkas):
    lembar = pd.read_excel(berkas, sheet_name=None, usecols=[
        'woid', 'type_motor', 'tahun_rakit', 'kmmotor', 'total_njb',
        'total_nsc', 'jenis_service'])
    baris = pd.concat(lembar.values())
    layanan = (baris.dropna(subset=['jenis_service'])
               .groupby('woid').jenis_service.agg(lambda s: kelompok(set(s))))
    data = baris.drop_duplicates('woid').copy()
    data['kelompok'] = data.woid.map(layanan)
    data['biaya_akhir'] = data.total_njb + data.total_nsc
    data['tahun'] = data.tahun_rakit.where(
        data.tahun_rakit.between(1990, 2025))
    data['kilometer'] = data.kmmotor.where(data.kmmotor.between(1, 300_000))
    data['merek'] = 'HONDA'
    data['model'] = ['MOTOR ' + (m[0] if (m := re.search(
        MODEL_MOTOR, str(t).upper())) else 'LAIN') for t in data.type_motor]
    data['plat'] = 'motor' + data.woid.astype(str)
    data['jenis_kendaraan'] = 'motor'
    data = data[data.biaya_akhir >= 1_000]
    return data.dropna(subset=['tahun', 'kilometer', 'kelompok'])


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    mobil = data_mobil(Path(sys.argv[1]))
    print(f'mobil: {len(mobil)} servis, {mobil.plat.nunique()} kendaraan')
    motor = data_motor(Path(sys.argv[2]))
    print(f'motor: {len(motor)} kunjungan')

    data = pd.concat([mobil, motor], ignore_index=True)
    nomor, unik = pd.factorize(data.plat)
    data['kode_kendaraan'] = np.random.default_rng().permutation(
        len(unik))[nomor]
    data['kelompok'] = data.kelompok.map(lambda k: '|'.join(sorted(k)))
    kolom = ['jenis_kendaraan', 'kode_kendaraan', 'merek', 'model', 'tahun',
             'kilometer', 'kelompok', 'biaya_akhir']
    HASIL.parent.mkdir(exist_ok=True)
    data[kolom].to_csv(HASIL, index=False)
    print(f'{len(data)} baris disimpan ke {HASIL}')


if __name__ == '__main__':
    main()
