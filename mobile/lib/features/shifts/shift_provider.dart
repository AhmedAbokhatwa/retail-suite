import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import 'shift_service.dart';

final shiftServiceProvider = Provider((ref) => ShiftService(ref.watch(apiClientProvider)));
