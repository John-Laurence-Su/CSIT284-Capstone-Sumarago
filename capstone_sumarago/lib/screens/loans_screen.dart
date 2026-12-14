import 'package:flutter/material.dart';

import 'package:capstone_sumarago/services/library_scope.dart';
import 'package:capstone_sumarago/services/library_service.dart';
import 'package:capstone_sumarago/services/session_scope.dart';
import 'package:capstone_sumarago/utils/error_text.dart';
import 'package:capstone_sumarago/widget/loan_card.dart';
import 'book_detail_screen.dart';

class LoansScreen extends StatefulWidget {
  const LoansScreen({super.key});

  @override
  State<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends State<LoansScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  LoanFilter _filter = LoanFilter.active;
  bool _mineOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Runs a Firestore action and shows the result in a snackbar.
  Future<void> _run(Future<void> Function() action, String success) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(success)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(e))));
    }
  }

  Future<void> _confirmDelete(LibraryService service, String loanId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete loan record?'),
        content: Text('$loanId will be removed from history.'),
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
    if (ok == true) {
      await _run(() => service.deleteLoan(loanId), 'Loan record deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = LibraryScope.of(context);
    final session = SessionScope.of(context);
    final loans = service
        .searchLoans(_query, filter: _filter)
        .where((l) => !_mineOnly || l.memberId == session.memberId)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Loans')),
      body: service.loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: SearchBar(
                    controller: _searchController,
                    hintText: 'Search member ID, loan ID or book',
                    leading: const Icon(Icons.search),
                    trailing: [
                      if (_query.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                    ],
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<LoanFilter>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                            value: LoanFilter.active, label: Text('Active')),
                        ButtonSegment(
                            value: LoanFilter.returned,
                            label: Text('Returned')),
                        ButtonSegment(
                            value: LoanFilter.all, label: Text('All')),
                      ],
                      selected: {_filter},
                      onSelectionChanged: (s) =>
                          setState(() => _filter = s.first),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilterChip(
                      label: const Text('My loans only'),
                      selected: _mineOnly,
                      onSelected: (v) => setState(() => _mineOnly = v),
                    ),
                  ),
                ),
                Expanded(
                  child: loans.isEmpty
                      ? const Center(child: Text('No loans found'))
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 12),
                          itemCount: loans.length,
                          itemBuilder: (context, i) {
                            final loan = loans[i];
                            return LoanCard(
                              loan: loan,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      BookDetailScreen(bookId: loan.bookId),
                                ),
                              ),
                              onReturn: loan.isActive
                                  ? () => _run(
                                      () => service.returnBook(loan.id),
                                      'Book returned')
                                  : null,
                              onRenew: loan.isActive
                                  ? () => _run(
                                      () => service.renewLoan(loan.id),
                                      'Extended by 7 days')
                                  : null,
                              onDelete: loan.isActive
                                  ? null
                                  : () => _confirmDelete(service, loan.id),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
