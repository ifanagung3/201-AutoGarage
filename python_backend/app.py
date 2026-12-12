from flask import Flask, request, jsonify
from flask_cors import CORS
import pandas as pd
import joblib
import os
from datetime import datetime

app = Flask(__name__)
CORS(app)

# Load Trained Models
MODEL_COST_PATH = 'saved_models/model_cost.pkl'
MODEL_DURATION_PATH = 'saved_models/model_duration.pkl'

model_cost = None
model_duration = None

if os.path.exists(MODEL_COST_PATH) and os.path.exists(MODEL_DURATION_PATH):
    model_cost = joblib.load(MODEL_COST_PATH)
    model_duration = joblib.load(MODEL_DURATION_PATH)
    print("✅ Models loaded successfully.")
else:
    print("⚠️ Saved models not found. Please run train_model.py first.")

def generate_recommendation(service_type, mileage, component_count):
    recommendations = []
    if service_type == 'Tune Up':
        recommendations.append("Disarankan melakukan pemeriksaan filter udara & pembersihan throttle body")
    elif service_type == 'Servis Rutin':
        recommendations.append("Pemeriksaan tekanan angin & penggantian oli mesin berkala")
    elif service_type == 'AC Service':
        recommendations.append("Pembersihan evaporator dan ganti freon AC")
    else:
        recommendations.append("Pemeriksaan umum kondisi komponen kendaraan")

    if mileage > 50000:
        recommendations.append("Cek kondisi kampas rem dan minyak rem")
    if component_count > 3:
        recommendations.append("Gunakan suku cadang orisinal untuk daya tahan lebih lama")

    return " • ".join(recommendations)

@app.route('/health', methods=['GET'])
def health():
    return jsonify({
        "status": "online",
        "service": "201 Auto Garage ML API",
        "algorithm": "Random Forest Regression"
    }), 200

def _text(data, key, default):
    value = data.get(key, default)
    if not isinstance(value, str) or not value.strip() or len(value) > 80:
        raise ValueError(key)
    return value.strip()


def _int(data, key, default, low, high):
    value = data.get(key, default)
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


@app.route('/predict', methods=['POST'])
def predict():
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        return jsonify({"error": "Body harus berupa objek JSON.", "status": "failed"}), 400
    try:
        car_brand = _text(data, 'car_brand', 'Toyota')
        car_model = _text(data, 'car_model', 'Avanza')
        car_year = _int(data, 'car_year', 2018, 1980, datetime.now().year + 1)
        service_type = _text(data, 'service_type', 'Tune Up')
        mileage = _int(data, 'mileage', 75000, 0, 2000000)
        component_count = _int(data, 'component_count', 3, 0, 50)
    except ValueError as error:
        return jsonify({"error": f"Nilai '{error}' tidak valid.", "status": "failed"}), 400

    try:
        input_df = pd.DataFrame([{
            'car_brand': car_brand,
            'car_model': car_model,
            'car_year': car_year,
            'service_type': service_type,
            'mileage': mileage,
            'component_count': component_count
        }])

        if model_cost and model_duration:
            pred_cost = float(model_cost.predict(input_df)[0])
            pred_duration = float(model_duration.predict(input_df)[0])
        else:
            # Fallback estimation if model files not present
            pred_cost = 350000 + (component_count * 150000)
            pred_duration = 2.5 + (component_count * 0.3)

        # Round cost to nearest 5000
        estimated_cost = round(pred_cost / 5000) * 5000
        estimated_duration = round(pred_duration, 1)
        recommendation = generate_recommendation(service_type, mileage, component_count)

        return jsonify({
            "estimated_cost": estimated_cost,
            "estimated_duration": estimated_duration,
            "recommendation": recommendation,
            "status": "success"
        }), 200

    except Exception:
        # Detail error hanya di log server, tidak dikirim ke klien.
        app.logger.exception('Prediksi gagal')
        return jsonify({
            "error": "Prediksi gagal diproses.",
            "status": "failed"
        }), 500

if __name__ == '__main__':
    print("🚀 Starting 201 Auto Garage Random Forest API Server on port 5000...")
    # Debugger Werkzeug bisa menjalankan kode dari jaringan: hanya nyala bila
    # diminta lewat FLASK_DEBUG=1.
    app.run(host='0.0.0.0', port=5000,
            debug=os.environ.get('FLASK_DEBUG') == '1')
