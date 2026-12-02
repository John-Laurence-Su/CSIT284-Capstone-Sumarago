import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:capstone_sumarago/data/dummy_data.dart';
import 'package:capstone_sumarago/models/book.dart';
import 'package:capstone_sumarago/models/loan.dart';
import 'package:capstone_sumarago/repositories/library_repository.dart';
import 'package:capstone_sumarago/utils/error_text.dart';

enum AvailabilityFilter { all, available, borrowed }

enum LoanFilter { active, returned, all }

/// Keeps live copies of books and loans from the repository, and exposes
/// search plus the CRUD actions the screens call.
class LibraryService extends ChangeNotifier {
  LibraryService(this._repo) {
    _subscribe();
  }

  final LibraryRepository _repo;

  StreamSubscription<List<Book>>? _bookSub;
  StreamSubscription<List<Loan>>? _loanSub;

  List<Book> _books = const [];
  List<Loan> _loans = const [];
  bool _booksLoaded = false;
  bool _loansLoaded = false;
  Object? _error;

  /// Remembered so the borrow dialog can prefill it.
  String lastMemberId = '';

  // ---------------- state ----------------

  List<Book> get books => _books;
  List<Loan> get loans => _loans;
  bool get loading => _error == null && !(_booksLoaded && _loansLoaded);
  String? get errorMessage => _error == null ? null : errorText(_error!);

  void _subscribe() {
    _bookSub = _repo.watchBooks().listen(
      (b) {
        _books = b;
        _booksLoaded = true;
        notifyListeners();
      },
      onError: _onError,
    );
    _loanSub = _repo.watchLoans().listen(
      (l) {
        _loans = l;
        _loansLoaded = true;
        notifyListeners();
      },
      onError: _onError,
    );
  }

  void _onError(Object e) {
    _error = e;
    notifyListeners();
  }

  /// Re-subscribes after a loading error.
  void retry() {
    _bookSub?.cancel();
    _loanSub?.cancel();
    _error = null;
    _booksLoaded = false;
    _loansLoaded = false;
    notifyListeners();
    _subscribe();
  }

  @override
  void dispose() {
    _bookSub?.cancel();
    _loanSub?.cancel();
    super.dispose();
  }

  // ---------------- lookups ----------------

  Book? bookById(String id) {
    for (final b in _books) {
      if (b.id == id) return b;
    }
    return null;
  }

  Loan? loanById(String id) {
    for (final l in _loans) {
      if (l.id == id) return l;
    }
    return null;
  }

  Loan? activeLoanFor(Book book) {
    final id = book.activeLoanId;
    return id == null ? null : loanById(id);
  }

  List<Loan> loansForBook(String bookId) =>
      _loans.where((l) => l.bookId == bookId).toList().reversed.toList();

  // ---------------- search ----------------

  /// Search by title, author, genre, book ID or ISBN.
  List<Book> searchBooks(
    String query, {
    AvailabilityFilter filter = AvailabilityFilter.all,
  }) {
    final q = query.trim().toLowerCase();
    return _books.where((b) {
      final matches = q.isEmpty ||
          b.title.toLowerCase().contains(q) ||
          b.author.toLowerCase().contains(q) ||
          b.genre.toLowerCase().contains(q) ||
          b.id.toLowerCase().contains(q) ||
          (b.isbn ?? '').contains(q);
      if (!matches) return false;
      switch (filter) {
        case AvailabilityFilter.all:
          return true;
        case AvailabilityFilter.available:
          return b.isAvailable;
        case AvailabilityFilter.borrowed:
          return !b.isAvailable;
      }
    }).toList();
  }

  /// Search loans by loan ID, member ID, book ID or book title. Newest first.
  List<Loan> searchLoans(
    String query, {
    LoanFilter filter = LoanFilter.active,
  }) {
    final q = query.trim().toLowerCase();
    final result = _loans.where((l) {
      if (filter == LoanFilter.active && !l.isActive) return false;
      if (filter == LoanFilter.returned && l.isActive) return false;
      if (q.isEmpty) return true;
      return l.id.toLowerCase().contains(q) ||
          l.memberId.toLowerCase().contains(q) ||
          l.bookId.toLowerCase().contains(q) ||
          l.bookTitle.toLowerCase().contains(q);
    }).toList();
    return result.reversed.toList();
  }

  // ---------------- CRUD actions (throw on failure) ----------------

  Future<Book> addBook(Book draft) => _repo.addBook(draft);

  Future<void> updateBook(Book book) => _repo.updateBook(book);

  Future<void> deleteBook(String bookId) => _repo.deleteBook(bookId);

  Future<Loan> borrow({required String bookId, required String memberId}) async {
    final loan = await _repo.borrow(bookId: bookId, memberId: memberId);
    lastMemberId = loan.memberId;
    return loan;
  }

  Future<void> returnBook(String loanId) => _repo.returnBook(loanId);

  Future<void> renewLoan(String loanId) => _repo.renewLoan(loanId);

  Future<void> deleteLoan(String loanId) => _repo.deleteLoan(loanId);

  Future<void> addSampleBooks() => _repo.seedBooks(sampleBooks);
}
