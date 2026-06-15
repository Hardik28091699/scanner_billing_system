import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  final Connectivity _connectivity = Connectivity();

  // Stream of online status
  Stream<bool> get isOnline {
    return _connectivity.onConnectivityChanged.map((results) {
      return results.any((result) => result != ConnectivityResult.none);
    });
  }

  // Stream that fires only when connectivity is restored from offline
  Stream<void> get onReconnect {
    // Keep track of the last known state to detect transitions from offline to online
    bool wasOffline = false;
    
    final controller = StreamController<void>.broadcast();
    
    isOnline.listen((online) {
      if (online) {
        if (wasOffline) {
          controller.add(null);
        }
        wasOffline = false;
      } else {
        wasOffline = true;
      }
    });

    return controller.stream;
  }

  // Check current online status
  Future<bool> checkConnection() async {
    final results = await _connectivity.checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }
}
