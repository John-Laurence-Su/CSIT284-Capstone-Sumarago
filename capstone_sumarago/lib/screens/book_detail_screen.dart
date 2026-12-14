import 'package:flutter/material.dart';

import 'package:capstone_sumarago/models/book.dart';
import 'package:capstone_sumarago/services/library_scope.dart';
import 'package:capstone_sumarago/services/library_service.dart';
import 'package:capstone_sumarago/utils/date_utils.dart';
import 'package:capstone_sumarago/utils/error_text.dart';
import 'package:capstone_sumarago/services/session_scope.dart';
import 'package:capstone_sumarago/widget/status_chip.dart';
import 'book_form_screen.dart';

class BookDetailScreen extends StatelessWidget {
  const BookDetailScreen({super.key, required this.bookId});

  final String bookId;

  Future<void> _borrow(
      BuildContext context, LibraryService service, Book book) async {
    final messenger = ScaffoldMessenger.of(context);
    final session = SessionScope.of(context);
    final memberId = session.memberId;
    if (memberId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Borrow book'),
        content: Text(
          'Borrow "${book.title}" as ${session.name} ($memberId)?\n\n'
          'Loan period: 14 days.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Borrow'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final loan = await service.borrow(bookId: book.id, memberId: memberId);
      messenger.showSnackBar(SnackBar(
          content: Text('Borrowed (${loan.id}). Due ${formatDate(loan.dueAt)}')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(e))));
    }
  }

  Future<void> _return(
      BuildContext context, LibraryService service, String loanId) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await service.returnBook(loanId);
      messenger.showSnackBar(const SnackBar(content: Text('Book returned')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(e))));
    }
  }

  Future<void> _delete(
      BuildContext context, LibraryService service, Book book) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete book?'),
        content: Text('"${book.title}" (${book.id}) will be removed. '
            'Past loan records are kept.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await service.deleteBook(book.id);
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Book deleted')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = LibraryScope.of(context);
    final book = service.bookById(bookId);
    if (book == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Book not found')),
      );
    }

    final activeLoan = service.activeLoanFor(book);
    final history = service.loansForBook(bookId);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(book.id),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => BookFormScreen(book: book)),
            ),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context, service, book),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(book.title, style: textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(book.author, style: textTheme.titleMedium),
          const SizedBox(height: 12),
          Row(
            children: [
              book.isAvailable
                  ? StatusChip.available()
                  : (activeLoan?.isOverdue ?? false)
                      ? StatusChip.overdue()
                      : StatusChip.borrowed(),
            ],
          ),
          const SizedBox(height: 16),
          _InfoRow(label: 'Book ID', value: book.id),
          _InfoRow(label: 'Genre', value: book.genre),
          _InfoRow(label: 'Year', value: '${book.year}'),
          if (book.isbn != null) _InfoRow(label: 'ISBN', value: book.isbn!),
          if (book.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(book.description),
          ],
          const SizedBox(height: 20),
          if (book.isAvailable)
            FilledButton.icon(
              icon: const Icon(Icons.bookmark_add_outlined),
              label: const Text('Borrow this book'),
              onPressed: () => _borrow(context, service, book),
            )
          else if (activeLoan != null) ...[
            Card(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Currently borrowed', style: textTheme.titleSmall),
                    const SizedBox(height: 6),
                    Text('Loan ${activeLoan.id}  •  Member ${activeLoan.memberId}'),
                    Text('Borrowed ${formatDate(activeLoan.borrowedAt)}'),
                    Text('Due ${formatDate(activeLoan.dueAt)}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.assignment_return_outlined),
              label: const Text('Mark as returned'),
              onPressed: () => _return(context, service, activeLoan.id),
            ),
          ] else
            const Text('Loading loan details...'),
          if (history.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text('Borrow history', style: textTheme.titleMedium),
            const SizedBox(height: 4),
            for (final l in history)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history),
                title: Text('${l.id}  •  Member ${l.memberId}'),
                subtitle: Text(
                  '${formatDate(l.borrowedAt)} → '
                  '${l.returnedAt != null ? formatDate(l.returnedAt!) : 'not returned'}',
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(label,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
