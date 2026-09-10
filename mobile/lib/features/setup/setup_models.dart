class SetupConfig {
  const SetupConfig({
    required this.setupComplete,
    this.company,
    this.warehouse,
    this.posProfile,
    this.defaultCustomer,
    this.priceList,
    this.paymentMethods = const [],
  });

  final bool setupComplete;
  final String? company;
  final String? warehouse;
  final String? posProfile;
  final String? defaultCustomer;
  final String? priceList;
  final List<String> paymentMethods;

  factory SetupConfig.fromJson(Map<String, dynamic> json) => SetupConfig(
        setupComplete: json['setup_complete'] == true,
        company: json['company']?.toString(),
        warehouse: json['warehouse']?.toString(),
        posProfile: json['pos_profile']?.toString(),
        defaultCustomer: json['default_customer']?.toString(),
        priceList: json['price_list']?.toString(),
        paymentMethods: (json['payment_methods'] as List? ?? []).map((e) => e.toString()).toList(),
      );

  SetupConfig copyWith({
    bool? setupComplete,
    String? company,
    String? warehouse,
    String? posProfile,
    String? defaultCustomer,
    String? priceList,
    List<String>? paymentMethods,
  }) {
    return SetupConfig(
      setupComplete: setupComplete ?? this.setupComplete,
      company: company ?? this.company,
      warehouse: warehouse ?? this.warehouse,
      posProfile: posProfile ?? this.posProfile,
      defaultCustomer: defaultCustomer ?? this.defaultCustomer,
      priceList: priceList ?? this.priceList,
      paymentMethods: paymentMethods ?? this.paymentMethods,
    );
  }
}
