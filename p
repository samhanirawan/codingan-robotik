#include <WiFi.h>
#include <WebServer.h>
#include <ESP32Servo.h>

// ================= GANTI DENGAN WIFI ANDA =================
const char* ssid     = "samsam";
const char* password = "shashaaa";

// ================= KONFIGURASI PIN =================
const int RELAY_PIN = 25; // Kontrol pompa air mini
const int SERVO_PIN = 13; // Kontrol servo pakan

// Pin modul lampu lalu lintas mini
const int LED_R_PIN = 26; // Merah
const int LED_Y_PIN = 27; // Kuning
const int LED_G_PIN = 14; // Hijau

// Kebanyakan modul relay aktif saat LOW (Active LOW)
const int RELAY_ON  = HIGH;
const int RELAY_OFF = LOW;

WebServer server(80);
Servo pakanServo;

bool pompaNyala = false;
bool ledMerah   = false;
bool ledKuning  = false;
bool ledHijau   = false;

const char index_html[] PROGMEM = R"rawliteral(
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Kontrol Kandang Ayam</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: system-ui, sans-serif; }
    body { background: #0f172a; color: #f8fafc; min-height: 100vh; display: flex; justify-content: center; align-items: center; padding: 20px; }
    .box { width: 100%; max-width: 400px; background: #1e293b; border: 1px solid #334155; border-radius: 16px; padding: 22px; }
    h1 { font-size: 1.3rem; margin-bottom: 6px; text-align: center; }
    .sub { font-size: 0.85rem; color: #94a3b8; text-align: center; margin-bottom: 20px; }
    .card { background: #0f172a; border: 1px solid #334155; border-radius: 12px; padding: 16px; margin-bottom: 14px; }
    .title { font-size: 0.95rem; font-weight: 600; margin-bottom: 10px; display: flex; justify-content: space-between; align-items: center; }
    .badge { font-size: 0.78rem; padding: 3px 9px; border-radius: 999px; background: #334155; color: #cbd5e1; }
    .badge.on { background: rgba(16, 185, 129, 0.2); color: #34d399; }
    .row { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; }
    .row-3 { display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 8px; margin-bottom: 8px; }
    button { width: 100%; padding: 12px; border: none; border-radius: 10px; font-size: 0.92rem; font-weight: 600; cursor: pointer; transition: opacity 0.2s; }
    button:active { transform: scale(0.98); }
    .btn-on { background: #10b981; color: #052e16; }
    .btn-off { background: #ef4444; color: #ffffff; }
    .btn-feed { background: #f59e0b; color: #1c1917; }
    .btn-r { background: #7f1d1d; color: #fecaca; border: 1px solid #ef4444; }
    .btn-r.active { background: #ef4444; color: #ffffff; }
    .btn-y { background: #713f12; color: #fef08a; border: 1px solid #eab308; }
    .btn-y.active { background: #eab308; color: #1c1917; }
    .btn-g { background: #064e3b; color: #a7f3d0; border: 1px solid #10b981; }
    .btn-g.active { background: #10b981; color: #052e16; }
    .btn-alloff { background: #334155; color: #e2e8f0; padding: 9px; font-size: 0.85rem; }
    .info { text-align: center; font-size: 0.85rem; color: #38bdf8; min-height: 20px; margin-top: 6px; }
  </style>
</head>
<body>
  <div class="box">
    <h1>Kontrol Kandang Ayam</h1>
    <p class="sub">Kontrol pompa, pakan &amp; lampu via HP</p>

    <div class="card">
      <div class="title">
        <span>Pompa Air Minum</span>
        <span id="statusBadge" class="badge">MATI</span>
      </div>
      <div class="row">
        <button class="btn-on" onclick="setPompa('on')">Nyalakan</button>
        <button class="btn-off" onclick="setPompa('off')">Matikan</button>
      </div>
    </div>

    <div class="card">
      <div class="title">
        <span>Servo Pemberi Makan</span>
        <span class="badge">KATUP</span>
      </div>
      <button class="btn-feed" onclick="beriPakan()">Beri Pakan Sekarang</button>
    </div>

    <div class="card">
      <div class="title">
        <span>Lampu Lalu Lintas</span>
        <span id="lampuBadge" class="badge">MATI</span>
      </div>
      <div class="row-3">
        <button id="btnR" class="btn-r" onclick="toggleLampu('r')">Merah</button>
        <button id="btnY" class="btn-y" onclick="toggleLampu('y')">Kuning</button>
        <button id="btnG" class="btn-g" onclick="toggleLampu('g')">Hijau</button>
      </div>
      <button class="btn-alloff" onclick="toggleLampu('off')">Matikan Semua Lampu</button>
    </div>

    <div class="info" id="info"></div>
  </div>

  <script>
    function setInfo(msg) {
      document.getElementById('info').innerText = msg;
    }

    function updateUI(data) {
      // Format data dari ESP32: "pompa,merah,kuning,hijau" contoh "1,0,1,0"
      const parts = data.trim().split(',');
      if (parts.length < 4) return;

      const pompaNyala = parts[0] === '1';
      const b = document.getElementById('statusBadge');
      b.innerText = pompaNyala ? 'NYALA' : 'MATI';
      b.className = pompaNyala ? 'badge on' : 'badge';

      const r = parts[1] === '1';
      const y = parts[2] === '1';
      const g = parts[3] === '1';

      document.getElementById('btnR').className = r ? 'btn-r active' : 'btn-r';
      document.getElementById('btnY').className = y ? 'btn-y active' : 'btn-y';
      document.getElementById('btnG').className = g ? 'btn-g active' : 'btn-g';

      const lBadge = document.getElementById('lampuBadge');
      if (r || y || g) {
        lBadge.innerText = 'NYALA';
        lBadge.className = 'badge on';
      } else {
        lBadge.innerText = 'MATI';
        lBadge.className = 'badge';
      }
    }

    async function setPompa(aksi) {
      try {
        const res = await fetch('/pompa?aksi=' + aksi);
        updateUI(await res.text());
        setInfo(aksi === 'on' ? 'Pompa air menyala' : 'Pompa air mati');
      } catch (e) {
        setInfo('Gagal menghubungi ESP32');
      }
    }

    async function toggleLampu(warna) {
      try {
        const res = await fetch('/lampu?warna=' + warna);
        updateUI(await res.text());
        if (warna === 'off') setInfo('Semua lampu dimatikan');
        else setInfo('Status lampu diperbarui');
      } catch (e) {
        setInfo('Gagal menghubungi ESP32');
      }
    }

    async function beriPakan() {
      setInfo('Menggerakkan servo pakan...');
      try {
        await fetch('/pakan');
        setInfo('Pakan selesai diberikan');
      } catch (e) {
        setInfo('Gagal menghubungi ESP32');
      }
    }

    async function cekStatus() {
      try {
        const res = await fetch('/status');
        updateUI(await res.text());
      } catch (e) {}
    }

    cekStatus();
    setInterval(cekStatus, 3000);
  </script>
</body>
</html>
)rawliteral";

String getStatusString() {
  return String(pompaNyala ? "1" : "0") + "," +
         String(ledMerah   ? "1" : "0") + "," +
         String(ledKuning  ? "1" : "0") + "," +
         String(ledHijau   ? "1" : "0");
}

void aturPompa(bool nyala) {
  pompaNyala = nyala;
  digitalWrite(RELAY_PIN, pompaNyala ? RELAY_ON : RELAY_OFF);
}

void updateLampu() {
  digitalWrite(LED_R_PIN, ledMerah  ? HIGH : LOW);
  digitalWrite(LED_Y_PIN, ledKuning ? HIGH : LOW);
  digitalWrite(LED_G_PIN, ledHijau  ? HIGH : LOW);
}

void setup() {
  Serial.begin(115200);

  // Matikan relay sejak awal agar pompa tidak langsung menyala saat boot
  pinMode(RELAY_PIN, OUTPUT);
  aturPompa(false);

  // Setup pin lampu lalu lintas
  pinMode(LED_R_PIN, OUTPUT);
  pinMode(LED_Y_PIN, OUTPUT);
  pinMode(LED_G_PIN, OUTPUT);
  updateLampu();

  pakanServo.attach(SERVO_PIN);
  pakanServo.write(0);

  WiFi.begin(ssid, password);
  Serial.print("Menghubungkan ke WiFi");
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println();
  Serial.print("Buka di browser HP: http://");
  Serial.println(WiFi.localIP());

  server.on("/", []() {
    server.send_P(200, "text/html", index_html);
  });

  server.on("/status", []() {
    server.send(200, "text/plain", getStatusString());
  });

  server.on("/pompa", []() {
    if (server.hasArg("aksi")) {
      String aksi = server.arg("aksi");
      if (aksi == "on")  aturPompa(true);
      if (aksi == "off") aturPompa(false);
    }
    server.send(200, "text/plain", getStatusString());
  });

  server.on("/lampu", []() {
    if (server.hasArg("warna")) {
      String warna = server.arg("warna");
      if (warna == "r") ledMerah = !ledMerah;
      else if (warna == "y") ledKuning = !ledKuning;
      else if (warna == "g") ledHijau = !ledHijau;
      else if (warna == "off") {
        ledMerah = false;
        ledKuning = false;
        ledHijau = false;
      }
      updateLampu();
    }
    server.send(200, "text/plain", getStatusString());
  });

  server.on("/pakan", []() {
    pakanServo.write(90); // Buka saluran pakan
    delay(1500);          // Durasi pakan turun (ms)
    pakanServo.write(0);  // Tutup kembali saluran pakan
    server.send(200, "text/plain", "OK");
  });

  server.begin();
}

void loop() {
  server.handleClient();
}
