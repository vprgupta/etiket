import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'api_config.dart';

class RideSeatWsClient {
  final String wsBaseUrl;

  RideSeatWsClient({String? wsBaseUrl})
      : wsBaseUrl = wsBaseUrl ?? ApiConfig.wsBaseUrl;

  Stream<Map<String, dynamic>> connectTripSeats(String tripId) {
    final channel = WebSocketChannel.connect(
      Uri.parse('$wsBaseUrl/ws/trips/$tripId/seats'),
    );
    return channel.stream.map((event) {
      if (event is String) {
        return Map<String, dynamic>.from(jsonDecode(event) as Map);
      }
      return <String, dynamic>{};
    });
  }

  Stream<Map<String, dynamic>> connectTripTracking(String tripId) {
    final channel = WebSocketChannel.connect(
      Uri.parse('$wsBaseUrl/ws/trips/$tripId/tracking'),
    );
    return channel.stream.map((event) {
      if (event is String) {
        return Map<String, dynamic>.from(jsonDecode(event) as Map);
      }
      return <String, dynamic>{};
    });
  }
}
