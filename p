const int soundPin = 2;
const int ledPins[] = {10, 11, 12, 13};
const int jumlahLed = 4;
const int jedaLangkah = 150; // Kecepatan perpindahan LED (ms)

unsigned long debounceMs = 400;
unsigned long deteksiTerakhir = 0;

void setup() {
  pinMode(soundPin, INPUT);
  for (int i = 0; i < jumlahLed; i++) {
    pinMode(ledPins[i], OUTPUT);
    digitalWrite(ledPins[i], LOW);
  }
  Serial.begin(9600);
}

void jalankanEfekLed() {
  for (int i = 0; i < jumlahLed; i++) {
    digitalWrite(ledPins[i], HIGH);
    delay(jedaLangkah);
    digitalWrite(ledPins[i], LOW);
  }
}

void loop() {
  if (digitalRead(soundPin) == HIGH) {
    unsigned long sekarang = millis();
    if (sekarang - deteksiTerakhir > debounceMs) {
      deteksiTerakhir = sekarang;
      Serial.println("Suara terdeteksi -> Efek 4 LED berjalan");
      jalankanEfekLed();
    }
  }
}