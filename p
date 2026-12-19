#include <WiFi.h>
#include <WebServer.h>

// Ganti dengan nama dan password WiFi (harus jaringan 2.4 GHz)
const char* ssid = "Fanny";
const char* password = "f4n18309";

WebServer server(80);

// Pin LED Lampu Lalu Lintas
const int pinMerah = 25;
const int pinKuning = 26;
const int pinHijau = 27;

String statusAktif = "OFF";
bool modeOtomatis = false;
unsigned long waktuSebelumnya = 0;
int langkahOtomatis = 0;

void matikanSemua() {
  digitalWrite(pinMerah, LOW);
  digitalWrite(pinKuning, LOW);
  digitalWrite(pinHijau, LOW);
}

// Halaman utama Web Server dengan UI Modern
void handleRoot() {
  String html = R"rawliteral(
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Smart Home</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; }
    body {
      background: linear-gradient(135deg, #0f172a, #1e293b);
      color: #f8fafc;
      min-height: 100vh;
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      padding: 20px;
    }
    .container {
      background: rgba(30, 41, 59, 0.8);
      backdrop-filter: blur(10px);
      border: 1px solid rgba(255, 255, 255, 0.1);
      border-radius: 24px;
      padding: 30px;
      width: 100%;
      max-width: 380px;
      box-shadow: 0 20px 25px -5px rgba(0, 0, 0, 0.5);
      text-align: center;
    }
    h1 { font-size: 1.4rem; margin-bottom: 5px; letter-spacing: 0.5px; }
    p.subtitle { font-size: 0.85rem; color: #94a3b8; margin-bottom: 25px; }
    
    /* Visualisasi Tiang Lampu */
    .traffic-box {
      background: #090d16;
      width: 90px;
      padding: 15px;
      border-radius: 45px;
      margin: 0 auto 25px auto;
      display: flex;
      flex-direction: column;
      gap: 15px;
      border: 3px solid #334155;
      box-shadow: inset 0 0 15px rgba(0,0,0,0.9);
    }
    .bulb {
      width: 54px;
      height: 54px;
      border-radius: 50%;
      background: #1e293b;
      transition: all 0.3s ease;
    }
    .bulb.red.active { background: #ef4444; box-shadow: 0 0 25px #ef4444, 0 0 50px #ef4444; }
    .bulb.yellow.active { background: #eab308; box-shadow: 0 0 25px #eab308, 0 0 50px #eab308; }
    .bulb.green.active { background: #22c55e; box-shadow: 0 0 25px #22c55e, 0 0 50px #22c55e; }

    /* Grid Tombol Navigasi */
    .nav-grid {
      display: grid;
      grid-template-columns: repeat(3, 1fr);
      gap: 10px;
      margin-bottom: 15px;
    }
    .btn {
      border: none;
      border-radius: 14px;
      padding: 14px 10px;
      font-size: 0.9rem;
      font-weight: 600;
      cursor: pointer;
      color: white;
      transition: transform 0.15s, box-shadow 0.2s, opacity 0.2s;
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 5px;
    }
    .btn:active { transform: scale(0.94); }
    
    .btn-red { background: linear-gradient(145deg, #dc2626, #991b1b); box-shadow: 0 4px 12px rgba(220, 38, 38, 0.3); }
    .btn-yellow { background: linear-gradient(145deg, #eab308, #a16207); color: #0f172a; box-shadow: 0 4px 12px rgba(234, 179, 8, 0.3); }
    .btn-green { background: linear-gradient(145deg, #16a34a, #166534); box-shadow: 0 4px 12px rgba(22, 163, 74, 0.3); }
    
    .action-row {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 10px;
    }
    .btn-auto { background: linear-gradient(145deg, #2563eb, #1d4ed8); box-shadow: 0 4px 12px rgba(37, 99, 235, 0.3); }
    .btn-off { background: linear-gradient(145deg, #475569, #334155); }
    
    .status-badge {
      margin-top: 20px;
      display: inline-block;
      padding: 6px 14px;
      border-radius: 20px;
      background: rgba(15, 23, 42, 0.6);
      font-size: 0.8rem;
      color: #cbd5e1;
      border: 1px solid rgba(255,255,255,0.08);
    }
  </style>
</head>
<body>
  <div class="container">
    <h1>Smart Chicken Coop</h1>
    <p class="subtitle"><b>Kontrol Lampu Kandang</b></p>

    <!-- Visual Lampu di Web -->
    <div class="traffic-box">
      <div id="lamp-red" class="bulb red"></div>
      <div id="lamp-yellow" class="bulb yellow"></div>
      <div id="lamp-green" class="bulb green"></div>
    </div>

    <!-- Tombol Navigasi Warna -->
    <div class="nav-grid">
      <button class="btn btn-red" onclick="kirimPerintah('/merah')"><span>🛑</span>Merah</button>
      <button class="btn btn-yellow" onclick="kirimPerintah('/kuning')"><span>⚠️</span>Kuning</button>
      <button class="btn btn-green" onclick="kirimPerintah('/hijau')"><span>✅</span>Hijau</button>
    </div>

    <!-- Tombol Mode -->
    <div class="action-row">
      <button class="btn btn-auto" onclick="kirimPerintah('/auto')">🔄 Otomatis</button>
      <button class="btn btn-off" onclick="kirimPerintah('/off')">⏻ Matikan</button>
    </div>

    <div class="status-badge">Status: <strong id="status-text">OFF</strong></div>
  </div>

  <script>
    function updateUI(status) {
      document.getElementById('lamp-red').classList.remove('active');
      document.getElementById('lamp-yellow').classList.remove('active');
      document.getElementById('lamp-green').classList.remove('active');
      document.getElementById('status-text').innerText = status;

      if (status === 'MERAH') document.getElementById('lamp-red').classList.add('active');
      if (status === 'KUNING') document.getElementById('lamp-yellow').classList.add('active');
      if (status === 'HIJAU') document.getElementById('lamp-green').classList.add('active');
    }

    function kirimPerintah(url) {
      fetch(url)
        .then(response => response.text())
        .then(status => updateUI(status));
    }

    // Sinkronisasi status lampu setiap 500ms (berguna saat mode otomatis berjalan)
    setInterval(() => {
      fetch('/status')
        .then(response => response.text())
        .then(status => updateUI(status));
    }, 500);
  </script>
</body>
</html>
)rawliteral";
  server.send(200, "text/html", html);
}

void setMerah() {
  modeOtomatis = false;
  matikanSemua();
  digitalWrite(pinMerah, HIGH);
  statusAktif = "MERAH";
  server.send(200, "text/plain", statusAktif);
}

void setKuning() {
  modeOtomatis = false;
  matikanSemua();
  digitalWrite(pinKuning, HIGH);
  statusAktif = "KUNING";
  server.send(200, "text/plain", statusAktif);
}

void setHijau() {
  modeOtomatis = false;
  matikanSemua();
  digitalWrite(pinHijau, HIGH);
  statusAktif = "HIJAU";
  server.send(200, "text/plain", statusAktif);
}

void setAuto() {
  modeOtomatis = true;
  langkahOtomatis = 0;
  waktuSebelumnya = millis();
  statusAktif = "OTOMATIS";
  server.send(200, "text/plain", statusAktif);
}

void setOff() {
  modeOtomatis = false;
  matikanSemua();
  statusAktif = "OFF";
  server.send(200, "text/plain", statusAktif);
}

void getStatus() {
  server.send(200, "text/plain", statusAktif);
}

void setup() {
  Serial.begin(115200);
  pinMode(pinMerah, OUTPUT);
  pinMode(pinKuning, OUTPUT);
  pinMode(pinHijau, OUTPUT);
  matikanSemua();

  WiFi.begin(ssid, password);
  Serial.print("Menghubungkan ke WiFi");
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  
  Serial.println("\nTerhubung! Akses IP: " + WiFi.localIP().toString());

  server.on("/", handleRoot);
  server.on("/merah", setMerah);
  server.on("/kuning", setKuning);
  server.on("/hijau", setHijau);
  server.on("/auto", setAuto);
  server.on("/off", setOff);
  server.on("/status", getStatus);

  server.begin();
}

void loop() {
  server.handleClient();

  if (modeOtomatis) {
    unsigned long waktuSekarang = millis();
    if (langkahOtomatis == 0) {
      matikanSemua();
      digitalWrite(pinMerah, HIGH);
      statusAktif = "MERAH";
      if (waktuSekarang - waktuSebelumnya >= 4000) {
        waktuSebelumnya = waktuSekarang;
        langkahOtomatis = 1;
      }
    } else if (langkahOtomatis == 1) {
      matikanSemua();
      digitalWrite(pinHijau, HIGH);
      statusAktif = "HIJAU";
      if (waktuSekarang - waktuSebelumnya >= 4000) {
        waktuSebelumnya = waktuSekarang;
        langkahOtomatis = 2;
      }
    } else if (langkahOtomatis == 2) {
      matikanSemua();
      digitalWrite(pinKuning, HIGH);
      statusAktif = "KUNING";
      if (waktuSekarang - waktuSebelumnya >= 1500) {
        waktuSebelumnya = waktuSekarang;
        langkahOtomatis = 0;
      }
    }
  }
}
