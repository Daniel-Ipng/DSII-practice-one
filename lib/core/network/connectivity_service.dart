import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  ConnectivityService._();
  static final ConnectivityService instance = ConnectivityService._();

  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      Connectivity().onConnectivityChanged;

  Future<bool> get hayConexion async {
    final estados = await Connectivity().checkConnectivity();
    return estados.any(
      (e) =>
          e == ConnectivityResult.wifi ||
          e == ConnectivityResult.mobile ||
          e == ConnectivityResult.ethernet ||
          e == ConnectivityResult.bluetooth ||
          e == ConnectivityResult.vpn ||
          e == ConnectivityResult.other,
    );
  }
}
