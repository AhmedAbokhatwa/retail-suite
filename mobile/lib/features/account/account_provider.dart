import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import 'account_service.dart';

final accountServiceProvider = Provider((ref) => AccountService(ref.watch(apiClientProvider)));
