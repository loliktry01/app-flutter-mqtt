# Flutter MQTT IoT Dashboard Application

A cross-platform Android application built with **Flutter** designed to interface with an MQTT broker for real-time Internet of Things (IoT) monitoring and hardware control. The application tracks environmental telemetry data sent from an ESP32 microcontroller, stores metrics locally, and provides automated, rule-based indoor comfort recommendations.

---

## 🚀 Features

### 1. Secured MQTT Authentication
- Dynamic configuration form allowing custom Broker Address, Port, Username, and Password.
- Real-time connection lifecycle tracking (`Connected`, `Connecting`, `Disconnected`) with reactive UI states.

### 2. Remote Hardware Control (Publishing)
- Reactive toggle switch widget to trigger hardware state changes on the ESP32.
- **Topic:** `/polines/data/led`
- **Payload:** `1` (Turn On) or `0` (Turn Off)

### 3. Real-time Telemetry Dashboard (Subscribing)
- Subscribes and listens asynchronously to live sensor streams from the microcontroller:
  - **Temperature Topic:** `/polines/data/sensor/suhu`
  - **Humidity Topic:** `/polines/data/sensor/humidity`

### 4. Smart Recommendation Engine
- Local, deterministic rule-based processing unit evaluating real-time microclimate metrics.
- Provides immediate contextual feedback and alerts regarding indoor thermal comfort and ventilation rules.

### 5. Historical Logger (Local SQLite DB)
- Persistent offline logging mechanism utilizing an embedded SQLite relational database.
- Implements an automated data-retention guardrail that drops log entries older than 30 days to optimize smartphone storage overhead.

---

## 🛠️ Architecture & System Flow


```

[ Login Screen ] ---> Establishes & Validates MQTT Broker Session
|
v
[ Dashboard Screen ]
/              |             

/               |              

v                v               v
[ LED Toggle ]   [ Local Database ]  [ Recommendation Engine ]
Publishes 1 or 0   Stores incoming      Evaluates thresholds
to /data/led       telemetry data       & triggers live UI alerts

```

---

## 💻 Tech Stack & Dependencies

- **Framework:** Flutter (Dart)
- **MQTT Protocol Client:** `mqtt_client` (TCP/WebSocket connection wrapper)
- **Local Database Engine:** `sqflite` & `path` (Relational SQL implementation)
- **Utilities:** `intl` (ISO 8601 Timestamp formatting)

---

## 📂 Project Structure

```text
lib/
│
├── main.dart             # Application entry point, handles Login & Dashboard UI architecture
├── mqtt_manager.dart     # Core MQTT layer: manages connections, subscriptions, and publication packets
└── database_helper.dart  # SQLite operations: schema definitions, inserts, query parameters, and storage retention

```

---

## ⚙️ Setup & Installation Instructions

### Prerequisites

* Flutter SDK installed.
* Android Studio with up-to-date Android SDK Build-Tools.

### 1. Clone the Repository

```bash
git clone [https://github.com/YOUR_USERNAME/YOUR_REPOSITORY_NAME.git](https://github.com/YOUR_USERNAME/YOUR_REPOSITORY_NAME.git)
cd YOUR_REPOSITORY_NAME

```

### 2. Get Dependencies

Fetch the mandatory pub packages declared in the configuration file:

```bash
flutter pub get

```

### 3. Android Permission Check

Ensure that internet capabilities are active inside `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET" />

```

### 4. Build and Run

Connect your physical Android device via USB debugging or spin up an emulator, then execute:

```bash
flutter run

```

To compile a highly optimized release APK binary:

```bash
flutter build apk --release

```

---

## 📊 Database Schema Spec

### Table: `sensor_logs`

| Column Name | Data Type | Constraints | Description |
| --- | --- | --- | --- |
| `id` | INTEGER | PRIMARY KEY AUTOINCREMENT | Unique log constraint identifier. |
| `timestamp` | TEXT | NOT NULL | Standard ISO 8601 date-time payload string. |
| `temperature` | REAL | NOT NULL | Evaluated float metrics from `/polines/data/sensor/suhu`. |
| `humidity` | REAL | NOT NULL | Evaluated float metrics from `/polines/data/sensor/humidity`. |

---

## 📜 License

This project is open-source and available under the [MIT License](https://www.google.com/search?q=LICENSE).

```

### 💡 Tips tambahan setelah file ini dibuat:
1. Pastikan Anda sudah mengganti `YOUR_USERNAME` dan `YOUR_REPOSITORY_NAME` pada bagian *Setup Instructions* sesuai URL GitHub Anda.
2. Jika Anda ingin menambah tangkapan layar (*screenshot*) aplikasi agar lebih menarik, Anda bisa membuat folder baru bernama `screenshots/` di dalam proyek, lalu panggil di dalam `README.md` menggunakan sintaks Markdown: `![Dashboard](screenshots/dashboard.png)`.

```