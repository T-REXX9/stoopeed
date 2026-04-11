import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/app_update_service.dart';

final appUpdateServiceProvider = Provider((ref) {
  return AppUpdateService();
});

final checkForUpdateProvider = FutureProvider((ref) async {
  final service = ref.watch(appUpdateServiceProvider);
  return await service.checkForUpdate();
});
