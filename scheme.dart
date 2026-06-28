class Scheme {
  const Scheme({
    required this.name,
    required this.description,
    required this.eligibility,
    this.sourceUrl = 'https://www.india.gov.in',
  });

  final String name;
  final String description;
  final String eligibility;
  final String sourceUrl;
}
