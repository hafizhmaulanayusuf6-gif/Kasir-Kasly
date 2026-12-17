import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class ConnectivityMonitor {
  Future<bool> isOnline();
  Stream<bool> get onStatusChanged;
}

class DeviceConnectivityMonitor implements ConnectivityMonitor {
  DeviceConnectivityMonitor([Connectivity? connectivity])
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  bool _hasConnection(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  @override
  Future<bool> isOnline() async {
    final results = await _connectivity.checkConnectivity();
    return _hasConnection(results);
  }

  @override
  Stream<bool> get onStatusChanged =>
      _connectivity.onConnectivityChanged.map(_hasConnection).distinct();
}

final connectivityMonitorProvider = Provider<ConnectivityMonitor>((ref) {
  return DeviceConnectivityMonitor();
});
