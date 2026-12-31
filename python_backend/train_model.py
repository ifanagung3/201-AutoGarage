"""Melatih dan menguji model Random Forest untuk estimasi biaya servis.

    python train_model.py

Data latih disusun dengan siapkan_data.py. Pengujian hanya memakai data mobil:
80:20 per kendaraan, diulang 10 kali, dibandingkan dengan rata-rata biaya per
kelompok layanan dan regresi linear.
"""

import sys
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.ensemble import RandomForestRegressor
from sklearn.linear_model import LinearRegression
from sklearn.metrics import (mean_absolute_error,
                             mean_absolute_percentage_error,
                             mean_squared_error, r2_score)
from sklearn.model_selection import GroupShuffleSplit
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler

from fitur import ANGKA, KATEGORI, KOLOM, LAYANAN, SEMUA_KELOMPOK, baris

AKAR = Path(__file__).parent
DATA = AKAR / 'data' / 'dataset_sementara.csv'
MODEL = AKAR / 'saved_models' / 'model_cost.pkl'

# Layanan dengan contoh lebih sedikit dari ini tidak diprediksi.
MIN_CONTOH = 20


def muat_data():
    if not DATA.exists():
        sys.exit(f'{DATA} belum ada. Jalankan siapkan_data.py lebih dulu.')
    data = pd.read_csv(DATA)
    fitur = pd.DataFrame([
        baris(d.merek, d.model, d.tahun, d.kilometer, d.kelompok.split('|'),
              motor=d.jenis_kendaraan == 'motor')
        for d in data.itertuples()
    ], columns=KOLOM)
    return data, fitur


def olah(angka='passthrough'):
    # Merek dan model yang muncul kurang dari 5 kali, atau tidak ada di data
    # latih, masuk ke satu kategori "jarang".
    return ColumnTransformer([
        ('kategori', OneHotEncoder(handle_unknown='infrequent_if_exist',
                                   min_frequency=5, sparse_output=False),
         KATEGORI),
        ('angka', angka, ANGKA),
        ('layanan', 'passthrough', SEMUA_KELOMPOK),
    ])


def random_forest(seed=42):
    # Hyperparameter yang paling sering terpilih lewat GridSearchCV pada uji
    # awal data mobil.
    return make_pipeline(olah(), RandomForestRegressor(
        n_estimators=200, max_features=0.3, min_samples_leaf=2,
        random_state=seed, n_jobs=4))


def evaluasi(data, fitur):
    mobil = np.flatnonzero(data.jenis_kendaraan == 'mobil')
    motor = np.flatnonzero(data.jenis_kendaraan == 'motor')
    biaya = data.biaya_akhir.to_numpy(float)
    hasil = []
    pembagian = GroupShuffleSplit(10, test_size=0.2, random_state=42)
    for seed, (latih, uji) in enumerate(pembagian.split(
            mobil, groups=data.kode_kendaraan.iloc[mobil])):
        latih, uji = mobil[latih], mobil[uji]
        gabungan = np.r_[latih, motor]
        rata = data.iloc[latih].groupby('kelompok').biaya_akhir.mean()
        prediksi = {
            'Rata-rata per kelompok': data.kelompok.iloc[uji].map(rata)
            .fillna(biaya[latih].mean()),
        }
        for nama, model in {
            'Regresi linear': make_pipeline(olah(StandardScaler()),
                                            LinearRegression()),
            'Random Forest': random_forest(seed),
        }.items():
            model.fit(fitur.iloc[gabungan], biaya[gabungan])
            prediksi[nama] = model.predict(fitur.iloc[uji])
        for nama, nilai in prediksi.items():
            hasil.append({
                'model': nama,
                'MAE': mean_absolute_error(biaya[uji], nilai),
                'RMSE': mean_squared_error(biaya[uji], nilai) ** 0.5,
                'R2': r2_score(biaya[uji], nilai),
                'MAPE': 100 * mean_absolute_percentage_error(biaya[uji],
                                                             nilai),
            })
    return pd.DataFrame(hasil).groupby('model').mean()


def main():
    data, fitur = muat_data()
    mobil = data.jenis_kendaraan == 'mobil'
    print(f'{len(data)} transaksi: {mobil.sum()} mobil, {(~mobil).sum()} motor')

    metrik = evaluasi(data, fitur)
    print('\nRata-rata 10 pengujian pada data mobil')
    print(metrik.round({'MAE': 0, 'RMSE': 0, 'R2': 3, 'MAPE': 1}).to_string())

    contoh = {nama: int(fitur.loc[mobil, penentu].any(axis=1).sum())
              for nama, (_, penentu) in LAYANAN.items()}
    layanan = [nama for nama, jumlah in contoh.items() if jumlah >= MIN_CONTOH]
    print('\nContoh servis mobil per layanan katalog:', contoh)

    model = random_forest().fit(fitur, data.biaya_akhir)
    # Satu permintaan API hanya berisi satu baris; tanpa thread lebih cepat.
    model[-1].set_params(n_jobs=1)
    MODEL.parent.mkdir(exist_ok=True)
    joblib.dump({'model': model, 'layanan': layanan,
                 'metrik': metrik.loc['Random Forest'].to_dict()},
                MODEL, compress=3)
    print(f'\nModel disimpan ke {MODEL} ({MODEL.stat().st_size / 1e6:.0f} MB)')


if __name__ == '__main__':
    main()
