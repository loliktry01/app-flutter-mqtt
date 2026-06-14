import 'package:flutter/material.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'database_helper.dart';
import 'mqtt_manager.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MQTT IoT Dashboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}

// ==========================================
// 1. SCREEN HALAMAN LOGIN
// ==========================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _serverController = TextEditingController(text: 'broker.hivemq.com'); // Sesuai dengan konfigurasi broker
  final _portController = TextEditingController(text: '1883');
  final _userController = TextEditingController();
  final _passController = TextEditingController();

  bool _isLoading = false;
  String _errorMessage = '';

  void _handleConnect() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    int port = int.tryParse(_portController.text) ?? 1883;
    
    // Instance temporary hanya untuk mengecek validasi koneksi saat login
    MqttManager tempManager = MqttManager(
      onConnectionStateChanged: (state) {},
      onMessageReceived: (topic, message) {},
    );

    bool success = await tempManager.connect(
      _serverController.text,
      port,
      _userController.text,
      _passController.text,
    );

    setState(() {
      _isLoading = false;
    });

    if (success) {
      // Putus koneksi temporary sebelum pindah screen agar data pass-over bersih
      tempManager.disconnect(); 

      // Pindah ke halaman Dashboard membawa data credentials
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => DashboardScreen(
            server: _serverController.text,
            port: port,
            username: _userController.text,
            password: _passController.text,
          ),
        ),
      );
    } else {
      setState(() {
        _errorMessage = 'Gagal terhubung ke broker. Periksa kembali konfigurasi Anda.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MQTT Server Login'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.cloud_sync, size: 64, color: Colors.blueAccent),
                  const SizedBox(height: 16),
                  Text(
                    'MQTT Broker Settings',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  TextField(controller: _serverController, decoration: const InputDecoration(labelText: 'Broker Address', prefixIcon: Icon(Icons.dns))),
                  TextField(controller: _portController, decoration: const InputDecoration(labelText: 'Port', prefixIcon: Icon(Icons.numbers)), keyboardType: TextInputType.number),
                  TextField(controller: _userController, decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.person))),
                  TextField(controller: _passController, decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock)), obscureText: true),
                  const SizedBox(height: 24),
                  if (_errorMessage.isNotEmpty) ...[
                    Text(_errorMessage, style: const TextStyle(color: Colors.red, fontSize: 13), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                  ],
                  ElevatedButton(
                    onPressed: _isLoading ? null : _handleConnect,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: _isLoading 
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Connect to Broker', style: TextStyle(fontSize: 16)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 2. SCREEN HALAMAN DASHBOARD
// ==========================================
class DashboardScreen extends StatefulWidget {
  final String server;
  final int port;
  final String username;
  final String password;

  const DashboardScreen({
    super.key,
    required this.server,
    required this.port,
    required this.username,
    required this.password,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late MqttManager mqttManager;
  MqttConnectionState connectionState = MqttConnectionState.disconnected;

  double currentTemperature = 0.0;
  double currentHumidity = 0.0;
  bool isLedOn = false;
  List<Map<String, dynamic>> historyLogs = [];

  @override
  void initState() {
    super.initState();
    _initMqttAndLoadHistory();
  }

  void _initMqttAndLoadHistory() {
    mqttManager = MqttManager(
      onConnectionStateChanged: (state) {
        if (mounted) setState(() => connectionState = state);
      },
      onMessageReceived: (topic, message) async {
        double? value = double.tryParse(message);
        if (value != null) {
          if (mounted) {
            setState(() {
              if (topic == 'polines/data/sensor/suhu') {
                currentTemperature = value;
              } else if (topic == 'polines/data/sensor/humidity') {
                currentHumidity = value;
              }
            });
          }
          await DatabaseHelper.instance.insertLog(currentTemperature, currentHumidity);
          _loadHistory();
        }
      },
    );

    // Otomatis connect menggunakan parameter yang di-passing dari LoginScreen
    mqttManager.connect(widget.server, widget.port, widget.username, widget.password);
    _loadHistory();
  }

  void _loadHistory() async {
    final logs = await DatabaseHelper.instance.fetchLogs();
    if (mounted) setState(() => historyLogs = logs);
  }

  String getRecommendation() {
    if (currentTemperature == 0.0 && currentHumidity == 0.0) {
      return "Menunggu data sensor dari ESP32...";
    }
    if (currentTemperature > 30.0) {
      return "⚠️ Suhu ruangan tinggi (${currentTemperature}°C). Pertimbangkan untuk menyalakan AC atau kipas angin.";
    }
    if (currentHumidity > 70.0) {
      return "💧 Kelembapan terlalu tinggi (${currentHumidity}%). Kamar berpotensi lembap, buka ventilasi udara.";
    }
    return "✅ Kondisi ruangan ideal dan nyaman.";
  }

  void _handleLogout() {
    mqttManager.disconnect();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  @override
  void dispose() {
    mqttManager.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isConnected = connectionState == MqttConnectionState.connected;

    return Scaffold(
      appBar: AppBar(
        title: const Text('IoT Dashboard'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _handleLogout,
            tooltip: 'Disconnect & Logout',
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status Koneksi Bar
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              decoration: BoxDecoration(
                color: isConnected ? Colors.green[50] : Colors.orange[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(isConnected ? Icons.check_circle : Icons.warning, color: isConnected ? Colors.green : Colors.orange),
                  const SizedBox(width: 10),
                  Text(
                    'Broker Status: ${connectionState.toString().split('.').last.toUpperCase()}',
                    style: TextStyle(fontWeight: FontWeight.bold, color: isConnected ? Colors.green[900] : Colors.orange[900]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // --- SECTION 1: HARDWARE CONTROL (LED) ---
            Card(
              color: isLedOn ? Colors.yellow[50] : Colors.grey[100],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Status LED', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        Text('Topic: /polines/data/led', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                      ],
                    ),
                    Switch(
                      value: isLedOn,
                      onChanged: !isConnected ? null : (value) {
                        setState(() => isLedOn = value);
                        mqttManager.publishLED(value);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // --- SECTION 2: REAL-TIME TELEMETRY ---
            Row(
              children: [
                Expanded(
                  child: Card(
                    color: Colors.orange[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          const Icon(Icons.thermostat, color: Colors.orange, size: 40),
                          const Text('Suhu', style: TextStyle(fontWeight: FontWeight.w500)),
                          Text('${currentTemperature}°C', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Card(
                    color: Colors.blue[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          const Icon(Icons.water_drop, color: Colors.blue, size: 40),
                          const Text('Kelembapan', style: TextStyle(fontWeight: FontWeight.w500)),
                          Text('${currentHumidity}%', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // --- SECTION 3: RECOMMENDATION ENGINE ---
            Card(
              color: Colors.blueGrey[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Saran Pintar:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                    const SizedBox(height: 6),
                    Text(getRecommendation(), style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // --- SECTION 4: HISTORICAL LOGS ---
            Text('Histori Sensor (SQLite Lokal)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            historyLogs.isEmpty
                ? const Center(child: Padding(padding: EdgeInsets.all(20.0), child: Text('Belum ada histori data masuk.', style: TextStyle(color: Colors.grey))))
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: historyLogs.length,
                    itemBuilder: (context, index) {
                      final log = historyLogs[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: const Icon(Icons.history, color: Colors.blueGrey),
                          title: Text('Suhu: ${log['temperature']}°C | Kelembapan: ${log['humidity']}%'),
                          subtitle: Text('${log['timestamp']}', style: const TextStyle(fontSize: 11)),
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }
}