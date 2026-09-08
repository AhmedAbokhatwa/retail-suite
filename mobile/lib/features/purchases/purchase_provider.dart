import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import 'purchase_service.dart';

final purchaseServiceProvider = Provider((ref) => PurchaseService(ref.watch(apiClientProvider)));
