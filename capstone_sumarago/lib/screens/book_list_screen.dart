import 'package:flutter/material.dart';

import 'package:capstone_sumarago/services/library_scope.dart';
import 'package:capstone_sumarago/services/library_service.dart';
import 'package:capstone_sumarago/services/session_scope.dart';
import 'package:capstone_sumarago/utils/error_text.dart';
import 'package:capstone_sumarago/widget/book_card.dart';
import 'book_detail_screen.dart';
import 'book_form_screen.dart';

class BookListScreen extends StatefulWidget {
  const BookListScreen({super.key});

  @override
  State<BookListScreen> createState() => _BookListScreenState();
}

class _BookListScreenState extends State<BookListScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  AvailabilityFilter _filter = AvailabilityFilter.all;
  bool _seeding = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openForm() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const BookFormScreen()),
    );
  }

  Future<void> _seed(LibraryService service) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _seeding = true);
    try {
      await service.addSampleBooks();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(e))));
    } finally {
      if (mounted) setState(() => _seeding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = LibraryScope.of(context);
    final session = SessionScope.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Books'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Account',
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (value) {
              if (value == 'switch') session.signOut();
            },
            itemBuilder: (_) => [
              PopupMenuItem<String>(
                enabled: false,
                child: Text('${session.name}\n${session.memberId}'),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'switch',
                child: Text('Switch user'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Add book'),
      ),
      body: _buildBody(service),
    );
  }

  Widget _buildBody(LibraryService service) {
    if (service.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 40),
              const SizedBox(height: 12),
              Text(service.errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: service.retry,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (service.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (service.books.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.menu_book_outlined, size: 48),
              const SizedBox(height: 12),
              const Text('No books yet'),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: _seeding ? null : () => _seed(service),
                child: Text(_seeding ? 'Adding...' : 'Add sample books'),
              ),
            ],
          ),
        ),
      );
    }

    final books = service.searchBooks(_query, filter: _filter);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: SearchBar(
            controller: _searchController,
            hintText: 'Search title, author, genre or ID',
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<AvailabilityFilter>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: AvailabilityFilter.all, label: Text('All')),
                ButtonSegment(
                    value: AvailabilityFilter.available,
                    label: Text('Available')),
                ButtonSegment(
                    value: AvailabilityFilter.borrowed,
                    label: Text('Borrowed')),
              ],
              selected: {_filter},
              onSelectionChanged: (s) => setState(() => _filter = s.first),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${books.length} book${books.length == 1 ? '' : 's'}',
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        ),
        Expanded(
          child: books.isEmpty
              ? const Center(child: Text('No books found'))
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: books.length,
                  itemBuilder: (context, i) {
                    final book = books[i];
                    return BookCard(
                      book: book,
                      available: book.isAvailable,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => BookDetailScreen(bookId: book.id),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
