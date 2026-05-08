import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

/// Checks if the device has real internet access (not just a local network).
/// Used to decide whether to show the app or the connection error screen.
class ConnectivityService {
  /// Returns true if the device has internet access; false otherwise.
  Future<bool> hasConnection() async {
    return InternetConnection().hasInternetAccess;
  }
}
