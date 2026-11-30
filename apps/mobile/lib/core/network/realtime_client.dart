import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config/app_config.dart';

class RealtimeEvent {
  final String eventType; // "report_created", "report_confirmed", "crowd_updated", etc.
  final String? stationId;
  final Map<String, dynamic> payload;
  final DateTime timestamp;

  RealtimeEvent({
    required this.eventType,
    this.stationId,
    required this.payload,
    required this.timestamp,
  });

  factory RealtimeEvent.fromJson(Map<String, dynamic> json) {
    return RealtimeEvent(
      eventType: json['event_type'] as String? ?? 'unknown',
      stationId: json['station_id'] as String?,
      payload: (json['payload'] as Map<String, dynamic>?) ?? {},
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class RealtimeClient {
  static RealtimeClient? _instance;
  static RealtimeClient get instance => _instance ??= RealtimeClient._();

  RealtimeClient._();

  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  final _eventController = StreamController<RealtimeEvent>.broadcast();
  bool _isConnected = false;
  bool _isDisposed = false;
  String? _currentStationFilter;
  Timer? _reconnectTimer;
  int _retrySeconds = 2;

  Stream<RealtimeEvent> get events => _eventController.stream;
  bool get isConnected => _isConnected;

  void connect({String? stationId}) {
    if (_isDisposed) return;
    _currentStationFilter = stationId;

    _disconnectChannel();

    var url = AppConfig.wsUrl;
    if (stationId != null && stationId.isNotEmpty) {
      url += '?station_id=$stationId';
    }

    try {
      final uri = Uri.parse(url);
      _channel = WebSocketChannel.connect(uri);
      _isConnected = true;
      _retrySeconds = 2; // reset backoff

      _subscription = _channel?.stream.listen(
        (data) {
          try {
            final decoded = json.decode(data as String) as Map<String, dynamic>;
            final event = RealtimeEvent.fromJson(decoded);
            _eventController.add(event);
          } catch (e) {
            debugPrint('RealtimeClient parse error: $e');
          }
        },
        onError: (err) {
          debugPrint('RealtimeClient error: $err');
          _scheduleReconnect();
        },
        onDone: () {
          debugPrint('RealtimeClient connection closed');
          _scheduleReconnect();
        },
        cancelOnError: false,
      );
    } catch (e) {
      debugPrint('RealtimeClient connect exception: $e');
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    _isConnected = false;
    _disconnectChannel();
    if (_isDisposed) return;

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: _retrySeconds), () {
      if (!_isDisposed) {
        debugPrint('RealtimeClient attempting reconnect...');
        _retrySeconds = (_retrySeconds * 2).clamp(2, 30);
        connect(stationId: _currentStationFilter);
      }
    });
  }

  void _disconnectChannel() {
    _subscription?.cancel();
    _subscription = null;
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    _isConnected = false;
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _disconnectChannel();
  }

  void dispose() {
    _isDisposed = true;
    disconnect();
    _eventController.close();
  }
}
