import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/subscription_service.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({
    super.key,
    required this.subscriptionService,
  });

  final SubscriptionService subscriptionService;

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  late Future<String> _tierFuture;
  String _selectedTier = 'Free';
  bool _saving = false;

  static const _tiers = ['Free', 'Standard', 'Premium'];

  @override
  void initState() {
    super.initState();
    _tierFuture = _loadTier();
  }

  Future<String> _loadTier() async {
    final tier = await widget.subscriptionService.getMySubscriptionTier();

    if (mounted) {
      setState(() {
        _selectedTier = _tiers.contains(tier) ? tier : 'Free';
      });
    }

    return tier;
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
    });

    try {
      await widget.subscriptionService.updateMySubscriptionTier(_selectedTier);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Subscription changed to $_selectedTier.')),
        );

        setState(() {
          _tierFuture = _loadTier();
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  String _description(String tier) {
    switch (tier) {
      case 'Premium':
        return 'Access to Free, Standard, and Premium movies.';
      case 'Standard':
        return 'Access to Free and Standard movies.';
      default:
        return 'Access to movies marked as Free.';
    }
  }

  IconData _icon(String tier) {
    switch (tier) {
      case 'Premium':
        return Icons.workspace_premium_rounded;
      case 'Standard':
        return Icons.star_rounded;
      default:
        return Icons.movie_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Subscription'),
      ),
      body: FutureBuilder<String>(
        future: _tierFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Choose your plan',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'For this academic prototype, users can change their own subscription tier. In a real streaming service, this would be handled by payment processing.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.white70,
                            ),
                      ),
                      const SizedBox(height: 24),
                      ..._tiers.map((tier) {
                        final selected = _selectedTier == tier;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: () {
                              setState(() {
                                _selectedTier = tier;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(0xFFE50914).withOpacity(0.18)
                                    : const Color(0xFF12121A),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: selected
                                      ? const Color(0xFFE50914)
                                      : Colors.white12,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _icon(tier),
                                    color: selected
                                        ? const Color(0xFFE50914)
                                        : Colors.white70,
                                    size: 32,
                                  ),
                                  const SizedBox(width: 18),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tier,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _description(tier),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Radio<String>(
                                    value: tier,
                                    groupValue: _selectedTier,
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedTier = value ?? 'Free';
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: Icon(
                          _saving
                              ? Icons.hourglass_top_rounded
                              : Icons.save_rounded,
                        ),
                        label: Text(_saving ? 'Saving...' : 'Save subscription'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
