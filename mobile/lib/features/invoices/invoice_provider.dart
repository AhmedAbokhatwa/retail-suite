import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import 'invoice_list_service.dart';

final invoiceListServiceProvider = Provider((ref) => InvoiceListService(ref.watch(apiClientProvider)));
