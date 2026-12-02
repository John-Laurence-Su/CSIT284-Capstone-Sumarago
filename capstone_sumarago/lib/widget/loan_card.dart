import 'package:flutter/material.dart';

import 'package:capstone_sumarago/models/loan.dart';
import 'package:capstone_sumarago/utils/date_utils.dart';
import 'status_chip.dart';

class LoanCard extends StatelessWidget {
  const LoanCard({
    super.key,
    required this.loan,
    required this.onTap,
    this.onReturn,
    this.onRenew,
    this.onDelete,
  });

  final Loan loan;
  final VoidCallback onTap;
  final VoidCallback? onReturn;
  final VoidCallback? onRenew;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final StatusChip chip = !loan.isActive
        ? StatusChip.returned()
        : loan.isOverdue
            ? StatusChip.overdue()
            : StatusChip.borrowed();

    final String dateLine;
    if (loan.isActive) {
      final status = loan.isOverdue
          ? '${-loan.daysLeft} days late'
          : '${loan.daysLeft} days left';
      dateLine = 'Due ${formatDate(loan.dueAt)} ($status)';
    } else {
      dateLine = 'Returned ${formatDate(loan.returnedAt!)}';
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      loan.bookTitle.isEmpty ? loan.bookId : loan.bookTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  chip,
                ],
              ),
              const SizedBox(height: 6),
              Text('${loan.id}  •  ${loan.bookId}  •  Member ${loan.memberId}'),
              const SizedBox(height: 2),
              Text(dateLine),
              if (onReturn != null || onRenew != null || onDelete != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    spacing: 4,
                    children: [
                      if (onRenew != null)
                        TextButton.icon(
                          onPressed: onRenew,
                          icon: const Icon(Icons.update),
                          label: const Text('Renew +7d'),
                        ),
                      if (onReturn != null)
                        FilledButton.tonalIcon(
                          onPressed: onReturn,
                          icon: const Icon(Icons.assignment_return_outlined),
                          label: const Text('Return'),
                        ),
                      if (onDelete != null)
                        TextButton.icon(
                          onPressed: onDelete,
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Delete record'),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
