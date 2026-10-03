class CompanyInfo {
  const CompanyInfo({required this.company, required this.setupComplete});

  final String company;
  final bool setupComplete;

  factory CompanyInfo.fromJson(Map<String, dynamic> json) => CompanyInfo(
        company: json['company']?.toString() ?? '',
        setupComplete: json['setup_complete'] == true,
      );
}
