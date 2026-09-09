import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import 'reports_service.dart';

final reportsServiceProvider = Provider((ref) => ReportsService(ref.watch(apiClientProvider)));
