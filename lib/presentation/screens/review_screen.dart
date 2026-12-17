import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/failure.dart';
import '../../domain/task_repository.dart';
import '../../domain/task_request.dart';
import '../bloc/task_bloc.dart';
import '../form_widgets.dart';
import '../labels.dart';
import '../widgets.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen(this.draft, {super.key});

  final TaskDraft draft;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  var _sending = false;
  late var _quote = _fetchQuote();

  Future<Quote> _fetchQuote() =>
      context.read<TaskRepository>().quote(widget.draft);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = widget.draft;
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
      child: FutureBuilder(
        future: _quote,
        builder: (context, quote) => Scaffold(
          appBar: AppBar(title: Text(l10n.reviewTitle)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DetailsCard(
                category: draft.category,
                details: draft.details,
                preferredTime: draft.preferredTime,
                business: draft.business,
              ),
              const SizedBox(height: 12),
              switch (quote) {
                AsyncSnapshot(data: final q?) => PriceCard(
                  label: q.tripKm == null
                      ? l10n.serviceFee
                      : '${l10n.serviceFee}\n${l10n.roundTrip(l10n.km(q.tripKm!))}',
                  price: q.price,
                ),
                AsyncSnapshot(error: final Failure failure) => Column(
                  children: [
                    Text(l10n.errorText(failure.code)),
                    TextButton(
                      onPressed: () => setState(() => _quote = _fetchQuote()),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
              const SizedBox(height: 12),
              Text(l10n.demoPayment, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: busy || !quote.hasData
                    ? null
                    : () {
                        _sending = true;
                        context.read<TaskBloc>().add(TaskCreated(draft));
                      },
                icon: busy
                    ? const ButtonSpinner()
                    : const Icon(Icons.lock_outline),
                label: Text(l10n.payAndSend),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
