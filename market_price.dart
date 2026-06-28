class MarketPrice {
  const MarketPrice({
    required this.crop,
    required this.market,
    required this.pricePerQuintal,
    required this.trend,
  });

  final String crop;
  final String market;
  final int pricePerQuintal;
  final String trend;
}
