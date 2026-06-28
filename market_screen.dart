import 'package:flutter/material.dart';
import '../models/market_price.dart';
import '../services/market_service.dart';
import '../widgets/agro_card.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key, this.showAppBar = true});

  final bool showAppBar;
  static const route = '/market';

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  final MarketService _marketService = MarketService();
  final _searchController = TextEditingController();
  List<MarketPrice> _prices = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadPrices();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPrices() async {
    setState(() => _isLoading = true);
    final data = await _marketService.getPrices(query: _searchController.text.trim());
    if (mounted) {
      setState(() {
        _prices = data;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final body = RefreshIndicator(
      onRefresh: _loadPrices,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Mandi Crop Prices',
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Daily indicative mandi prices. Use search to filter by crop or market name.',
          ),
          const SizedBox(height: 16),
          
          // Search Box
          TextField(
            controller: _searchController,
            onChanged: (_) => _loadPrices(),
            decoration: InputDecoration(
              labelText: 'Search crop or market location',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _loadPrices();
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 20),

          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_prices.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    Icon(Icons.search_off, size: 48, color: scheme.onSurfaceVariant),
                    const SizedBox(height: 10),
                    const Text('No crop prices found for your query.'),
                  ],
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _prices.length,
              itemBuilder: (context, index) {
                final price = _prices[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: AgroCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: scheme.primaryContainer,
                        child: Text(
                          price.crop.substring(0, 1),
                          style: TextStyle(color: scheme.onPrimaryContainer, fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(
                        price.crop,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Row(
                        children: [
                          Icon(Icons.location_on_outlined, size: 14, color: scheme.primary),
                          const SizedBox(width: 4),
                          Text(price.market),
                        ],
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₹${price.pricePerQuintal} /q',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: scheme.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _buildTrendBadge(scheme, price.trend),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );

    if (!widget.showAppBar) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('Market Prices')),
      body: body,
    );
  }

  Widget _buildTrendBadge(ColorScheme scheme, String trend) {
    Color color = scheme.onSurfaceVariant;
    IconData icon = Icons.trending_flat;

    if (trend.toLowerCase() == 'up') {
      color = Colors.green.shade700;
      icon = Icons.trending_up;
    } else if (trend.toLowerCase() == 'down') {
      color = Colors.red.shade700;
      icon = Icons.trending_down;
    } else if (trend.toLowerCase() == 'volatile') {
      color = Colors.orange.shade700;
      icon = Icons.insights;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 2),
        Text(
          trend,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
        ),
      ],
    );
  }
}
