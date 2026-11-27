import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/task_request.dart';
import '../bloc/task_bloc.dart';
import '../labels.dart';
import '../widgets.dart';

class ReviewScreen extends StatelessWidget {
  const ReviewScreen({
    super.key,
    required this.category,
    required this.details,
    required this.preferredTime,
  });

  final TaskCategory category;
  final Map<TaskField, String> details;
  final DateTime? preferredTime;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.reviewTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DetailsCard(
            category: category,
            details: details,
            preferredTime: preferredTime,
          ),
          const SizedBox(height: 12),
          PriceCard(label: l10n.serviceFee, price: category.basePrice),
          const SizedBox(height: 12),
          Text(l10n.demoPayment, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              context.read<TaskBloc>().add(
                TaskCreated(category, details, preferredTime),
              );
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(l10n.requestSent)));
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            icon: const Icon(Icons.lock_outline),
            label: Text(l10n.payAndSend),
          ),
        ],
      ),
    );
  }
}
