"""Aturan pengelompokan yang dipakai bersama oleh penyiapan data, pelatihan,
dan API, supaya masukan dari aplikasi diolah persis seperti data latih."""

import re

import pandas as pd

# Kata kunci pada nama pekerjaan di catatan bengkel.
KELOMPOK = {
    'oli': r'\boli\b',
    'tuneup': r'tune ?up',
    'cuci': r'cuci|vacum|poles|salon',
    'cat': r'\bcat\b|dempul|body|bodi',
    'rem': r'\brem\b|kampas rem',
    'kopling': r'kopling',
    'ac': r'\bac\b|freon|evap|kompresor',
    'kaki': r'kaki|shock|ball ?joint|tie ?rod|bearing|laher|spooring|balanc',
    'mesin': r'mesin|dekklep|klep|piston|turun|overhaul|gasket|packing',
    'overhaul': r'over ?haul|turun mesin',
    'radiator': r'radiator|water ?pump',
    'listrik': r'lampu|alarm|audio|dinamo|accu|aki|klakson|power window'
               r'|central|kabel|scan',
    'transmisi': r'tran|gardan|matic',
    'filter': r'filter',
    'busi': r'busi',
    'belt': r'belt',
    'ban': r'\bban\b|velg',
    'service': r'^service$|service (?:berkala|ringan|besar)',
}
SEMUA_KELOMPOK = [*KELOMPOK, 'lain']

MEREK = {
    'TOYOTA': r'TOYOTA|AVANZA|KIJANG|INNOVA|VIOS|KAPSUL|RUSH|YARIS|FORTUNER'
              r'|COROLLA|CALYA|AGYA',
    'HONDA': r'HONDA|JAZZ|MOBILIO|BRIO|CRV|CR-V|CIVIC|CIELO|HRV',
    'DAIHATSU': r'D[AI]*HATSU|XENIA|TARUNA|TERIOS|TAFT|GRAN ?D ?MAX|AYLA'
                r'|SIGRA|FEROZA',
    'SUZUKI': r'SUZUKI|APV|ERTIGA|ESCUDO|KARIMUN|SIDEKICK|CARRY|SWIFT',
    'NISSAN': r'NISSAN|LIVINA|MARCH',
    'ISUZU': r'ISUZU|PANTHER',
    'MITSUBISHI': r'MITSUBI|XPANDER|PAJERO|L300|KUDA',
}
MODEL = (r'AVANZA|INNOVA|KIJANG|VIOS|RUSH|JAZZ|MOBILIO|CIELO|CR-?V|XENIA'
         r'|TARUNA|TERIOS|GRAN ?D ?MAX|APV|ERTIGA|ESCUDO|KARIMUN|SIDEKICK'
         r'|LIVINA|PANTHER')

# Layanan katalog 201 -> (nama pekerjaan sejenis di data, kelompok penentu).
# Layanan yang tidak tercantum tidak punya pekerjaan sejenis di data latih:
# Ganti Ban, Tuning ECU, Purging Diesel, dan Downpipe.
LAYANAN = {
    'Servis Berkala': (['service'], ['service']),
    'Ganti Oli Mesin & Transmisi': (['ganti oli mesin & tranmisi'], ['oli']),
    'Overhaul Mesin (Turun Mesin)': (['over haul mesin'], ['overhaul']),
    'Perawatan Sistem Rem & Understeel': (
        ['service rem', 'service kaki-kaki'], ['rem', 'kaki']),
    'AC Service': (['service ac'], ['ac']),
    'Tune Up': (['tune up'], ['tuneup']),
}

KATEGORI = ['merek', 'model']
ANGKA = ['tahun', 'kilometer', 'motor']
KOLOM = [*KATEGORI, *ANGKA, *SEMUA_KELOMPOK]


def kelompok(pekerjaan):
    """Kelompok layanan dari daftar nama pekerjaan pada satu servis."""
    hasil = set()
    for nama in pekerjaan:
        nama = str(nama).strip().lower()
        cocok = {k for k, pola in KELOMPOK.items() if re.search(pola, nama)}
        hasil |= cocok or {'lain'}
    return hasil


def merek_model(merek, model):
    """Merek dan model baku; None bila keduanya kosong."""
    teks = f'{merek or ""} {model or ""}'.upper().strip()
    if not teks:
        return None, None
    baku = next((m for m, pola in MEREK.items() if re.search(pola, teks)),
                'LAIN')
    cocok = re.search(MODEL, teks)
    nama = re.sub(r'[ -]', '', cocok[0]) if cocok else 'LAIN'
    return baku, nama


def baris(merek, model, tahun, kilometer, kelompok_layanan, motor=False):
    """Satu baris masukan model."""
    return {
        'merek': merek, 'model': model, 'tahun': tahun,
        'kilometer': kilometer, 'motor': int(motor),
        **{k: int(k in kelompok_layanan) for k in SEMUA_KELOMPOK},
    }


def masukan_katalog(merek, model, tahun, kilometer, layanan):
    """Masukan model untuk satu layanan katalog 201."""
    pekerjaan, _ = LAYANAN[layanan]
    merek, model = merek_model(merek, model)
    return pd.DataFrame(
        [baris(merek, model, tahun, kilometer, kelompok(pekerjaan))],
        columns=KOLOM)
