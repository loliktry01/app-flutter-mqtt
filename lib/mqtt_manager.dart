import 'dart:io';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class MqttManager {
  MqttServerClient? client;
  final Function(String topic, String message) onMessageReceived;
  final Function(MqttConnectionState state) onConnectionStateChanged;

  MqttManager({required this.onMessageReceived, required this.onConnectionStateChanged});

  Future<bool> connect(String server, int port, String username, String password) async {
    // Generate clientId acak agar tidak bentrok
    String clientId = 'flutter_mqtt_${DateTime.now().millisecondsSinceEpoch}';
    client = MqttServerClient.withPort(server, clientId, port);
    
    client!.logging(on: false);
    client!.keepAlivePeriod = 20;
    client!.onDisconnected = () => onConnectionStateChanged(MqttConnectionState.disconnected);
    client!.onConnected = () => onConnectionStateChanged(MqttConnectionState.connected);

    final connMessage = MqttConnectMessage()
        .withClientIdentifier(clientId)
        .startClean()
        .withWillQos(MqttQos.atLeastOnce);
    client!.connectionMessage = connMessage;

    try {
      onConnectionStateChanged(MqttConnectionState.connecting);
      await client!.connect(username, password);
    } catch (e) {
      print('MQTT Exception: $e');
      client!.disconnect();
      return false;
    }

    if (client!.connectionStatus!.state == MqttConnectionState.connected) {
      // Auto subscribe ke topik sensor setelah berhasil konek
      setupSubscriptions();
      return true;
    } else {
      client!.disconnect();
      return false;
    }
  }

  void setupSubscriptions() {
    client!.subscribe('polines/data/sensor/suhu', MqttQos.atMostOnce);
    client!.subscribe('polines/data/sensor/humidity', MqttQos.atMostOnce);

    client!.updates!.listen((List<MqttReceivedMessage<MqttMessage>> c) {
      final MqttPublishMessage recMess = c[0].payload as MqttPublishMessage;
      final String pt = MqttPublishPayload.bytesToStringAsString(recMess.payload.message);
      onMessageReceived(c[0].topic, pt);
    });
  }

  void publishLED(bool turnOn) {
    if (client?.connectionStatus!.state != MqttConnectionState.connected) return;
    
    final builder = MqttClientPayloadBuilder();
    builder.addString(turnOn ? '1' : '0');
    
    client!.publishMessage(
      'polines/data/led',
      MqttQos.atMostOnce,
      builder.payload!,
      retain: true,
    );
  }

  void disconnect() {
    client?.disconnect();
  }
}