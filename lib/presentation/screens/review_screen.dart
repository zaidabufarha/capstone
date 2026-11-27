import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/task_request.dart';
import '../bloc/task_bloc.dart';
import '../form_widgets.dart';
import '../labels.dart';
import '../widgets.dart';

class ReviewScreen extends StatefulWidget {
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
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  var _sending = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final busy = context.select<TaskBloc, bool>((bloc) => bloc.state.busy);
    return BlocListener<TaskBloc, TaskState>(
      listenWhen: (before, after) => _sending && before.busy && !after.busy,
      listener: (context, state) {
        _sending = false;
        // On failure we stay here, so nothing typed is lost.
        if (state.error != null) return;
        context.showMessage(l10n.requestSent);
        Navigator.of(context).popUntil((route) => route.isFirst);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.reviewTitle)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DetailsCard(
              category: widget.category,
              details: widget.details,
              preferredTime: widget.preferredTime,
            ),
            const SizedBox(height: 12),
            PriceCard(label: l10n.serviceFee, price: widget.category.basePrice),
            const SizedBox(height: 12),
            Text(l10n.demoPayment, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: busy
                  ? null
                  : () {
                      _sending = true;
                      context.read<TaskBloc>().add(
                        TaskCreated(
                          widget.category,
                          widget.details,
                          widget.preferredTime,
                        ),
                      );
                    },
              icon: busy
                  ? const ButtonSpinner()
                  : const Icon(Icons.lock_outline),
              label: Text(l10n.payAndSend),
            ),
          ],
        ),
      ),
    );
  }
}
