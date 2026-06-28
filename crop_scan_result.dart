class CropScanResult {
  const CropScanResult({
    required this.title,
    required this.confidence,
    required this.recommendation,
    this.plantName = '',
    this.scientificName = '',
    this.status = 'Healthy',
    this.diseaseName = 'N/A',
    this.symptoms = '',
    this.causes = '',
    this.prevention = '',
    this.treatment = '',
    this.organicTreatment = '',
    this.careInstructions = '',
    this.wateringAdvice = '',
    this.fertilizerSuggestions = '',
    this.sunlightRequirements = '',
    this.isIdentified = true,
    this.errorExplanation = '',
  });

  final String title;
  final double confidence;
  final String recommendation;
  final String plantName;
  final String scientificName;
  final String status;
  final String diseaseName;
  final String symptoms;
  final String causes;
  final String prevention;
  final String treatment;
  final String organicTreatment;
  final String careInstructions;
  final String wateringAdvice;
  final String fertilizerSuggestions;
  final String sunlightRequirements;
  final bool isIdentified;
  final String errorExplanation;
}
