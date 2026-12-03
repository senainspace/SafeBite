import 'profiles.dart';
import 'station.dart';

/// App-wide singletons (small app, no state-management package needed).
final profiles = ProfileStore();
final station = Station();
