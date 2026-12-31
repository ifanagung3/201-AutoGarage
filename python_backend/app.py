"""REST API estimasi biaya servis dengan Random Forest Regression."""

import os
from datetime import datetime
from pathlib import Path

import joblib
from flask import Flask, jsonify, request
from flask_cors import CORS

from fitur import masukan_katalog

app = Flask(__name__)
CORS(app)

MODEL_PATH = Path(__file__).parent / 'saved_models' / 'model_cost.pkl'
bundle = joblib.load(MODEL_PATH) if MODEL_PATH.exists() else None


def _gagal(pesan, kode):
    return jsonify({'error': pesan, 'status': 'failed'}), kode


def _text(data, key):
    value = data.get(key)
    if not isinstance(value, str) or not value.strip() or len(value) > 80:
        raise ValueError(key)
    return value.strip()


def _int(data, key, low, high):
    value = data.get(key)
    # bool adalah turunan int di Python; tolak agar True tidak jadi 1.
    if isinstance(value, bool) or not isinstance(value, (int, float, str)):
        raise ValueError(key)
    try:
        number = int(float(value))
    except (ValueError, OverflowError):
        raise ValueError(key) from None
    if not low <= number <= high:
        raise ValueError(key)
    return number


@app.route('/health', methods=['GET'])
def health():
    return jsonify({
        'status': 'online' if bundle else 'model_missing',
        'service': '201 Auto Garage ML API',
        'algorithm': 'Random Forest Regression',
        'services': bundle['layanan'] if bundle else [],
    }), 200


@app.route('/predict', methods=['POST'])
def predict():
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        return _gagal('Body harus berupa objek JSON.', 400)
    try:
        car_brand = _text(data, 'car_brand')
        car_model = _text(data, 'car_model')
        car_year = _int(data, 'car_year', 1970, datetime.now().year + 1)
        service_type = _text(data, 'service_type')
        mileage = _int(data, 'mileage', 0, 2000000)
    except ValueError as error:
        return _gagal(f"Nilai '{error}' tidak valid.", 400)

    # Tanpa model atau tanpa data latih, tidak ada angka pengganti: aplikasi
    # menampilkan harga katalog.
    if bundle is None:
        return _gagal('Model belum dilatih. Jalankan train_model.py.', 503)
    if service_type not in bundle['layanan']:
        return _gagal('Belum cukup data untuk layanan ini.', 422)

    try:
        masukan = masukan_katalog(car_brand, car_model, car_year, mileage,
                                  service_type)
        biaya = float(bundle['model'].predict(masukan)[0])
    except Exception:
        # Detail error hanya di log server, tidak dikirim ke klien.
        app.logger.exception('Prediksi gagal')
        return _gagal('Prediksi gagal diproses.', 500)

    return jsonify({
        'estimated_cost': round(biaya / 5000) * 5000,
        'status': 'success',
    }), 200


if __name__ == '__main__':
    # Port 5000 dipakai AirPlay Receiver di macOS.
    port = int(os.environ.get('PORT', 5001))
    # Debugger Werkzeug bisa menjalankan kode dari jaringan: hanya nyala bila
    # diminta lewat FLASK_DEBUG=1.
    app.run(host='0.0.0.0', port=port,
            debug=os.environ.get('FLASK_DEBUG') == '1')
