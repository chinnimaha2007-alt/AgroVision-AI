import '../models/scheme.dart';

class SchemesService {
  static const List<Scheme> _schemes = [
    Scheme(
      name: 'PM-KISAN',
      description: 'Income support of ₹6,000 per year in three equal installments to all landholding farmer families.',
      eligibility: 'All landholding farmer families in India (subject to exclusion criteria).',
      sourceUrl: 'https://pmkisan.gov.in',
    ),
    Scheme(
      name: 'PM Fasal Bima Yojana (PMFBY)',
      description: 'Crop insurance support against yield losses due to non-preventable natural risks like drought, flood, pests, and diseases.',
      eligibility: 'All farmers growing notified crops in notified areas, including tenant farmers.',
      sourceUrl: 'https://pmfby.gov.in',
    ),
    Scheme(
      name: 'Soil Health Card Scheme',
      description: 'Provides soil health cards to farmers with crop-wise recommendations of nutrients and fertilizers required for individual farms.',
      eligibility: 'All farmers having operational agricultural land holdings in India.',
      sourceUrl: 'https://www.soilhealth.dac.gov.in',
    ),
    Scheme(
      name: 'Pradhan Mantri Krishi Sinchayee Yojana (PMKSY)',
      description: 'Focuses on creating sources of assured irrigation, promoting micro-irrigation ("Per Drop More Crop") and water conservation.',
      eligibility: 'All farmers, self-help groups, and cooperatives practicing farming.',
      sourceUrl: 'https://pmksy.gov.in',
    ),
  ];

  Future<List<Scheme>> getSchemes() async {
    return _schemes;
  }
}
