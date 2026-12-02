import 'package:flutter/material.dart';

import 'package:capstone_sumarago/models/book.dart';
import 'package:capstone_sumarago/services/library_scope.dart';
import 'package:capstone_sumarago/utils/error_text.dart';

/// Add a new book, or edit an existing one when [book] is given.
class BookFormScreen extends StatefulWidget {
  const BookFormScreen({super.key, this.book});

  final Book? book;

  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.book?.title);
  late final _author = TextEditingController(text: widget.book?.author);
  late final _genre = TextEditingController(text: widget.book?.genre);
  late final _year =
      TextEditingController(text: widget.book?.year.toString() ?? '');
  late final _isbn = TextEditingController(text: widget.book?.isbn);
  late final _description =
      TextEditingController(text: widget.book?.description);
  bool _saving = false;

  bool get _editing => widget.book != null;

  @override
  void dispose() {
    for (final c in [_title, _author, _genre, _year, _isbn, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final service = LibraryScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final isbn = _isbn.text.trim();
    final book = Book(
      id: widget.book?.id ?? '',
      title: _title.text.trim(),
      author: _author.text.trim(),
      genre: _genre.text.trim(),
      year: int.parse(_year.text.trim()),
      isbn: isbn.isEmpty ? null : isbn,
      description: _description.text.trim(),
    );

    setState(() => _saving = true);
    try {
      if (_editing) {
        await service.updateBook(book);
        messenger.showSnackBar(const SnackBar(content: Text('Book updated')));
      } else {
        final saved = await service.addBook(book);
        messenger.showSnackBar(
            SnackBar(content: Text('Book added (${saved.id})')));
      }
      navigator.pop();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(e))));
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _required(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? 'Enter $label' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit ${widget.book!.id}' : 'Add book'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(
                  labelText: 'Title', border: OutlineInputBorder()),
              textCapitalization: TextCapitalization.words,
              validator: (v) => _required(v, 'a title'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _author,
              decoration: const InputDecoration(
                  labelText: 'Author', border: OutlineInputBorder()),
              textCapitalization: TextCapitalization.words,
              validator: (v) => _required(v, 'an author'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _genre,
              decoration: const InputDecoration(
                  labelText: 'Genre', border: OutlineInputBorder()),
              textCapitalization: TextCapitalization.words,
              validator: (v) => _required(v, 'a genre'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _year,
              decoration: const InputDecoration(
                  labelText: 'Year published', border: OutlineInputBorder()),
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                if (n == null) return 'Enter a year, e.g. 1999';
                if (n < 1000 || n > DateTime.now().year + 1) {
                  return 'Enter a valid year';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _isbn,
              decoration: const InputDecoration(
                  labelText: 'ISBN (optional)', border: OutlineInputBorder()),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true),
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_editing ? 'Save changes' : 'Add book'),
            ),
          ],
        ),
      ),
    );
  }
}
