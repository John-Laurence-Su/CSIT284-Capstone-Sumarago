import 'dart:async';

import 'package:capstone_sumarago/models/book.dart';
import 'package:capstone_sumarago/models/loan.dart';
import 'library_repository.dart';

/// Same rules as the Firestore version, without any backend.
/// Used by tests so they run without Firebase.
class InMemoryLibraryRepository implements LibraryRepository {
  InMemoryLibraryRepository({List<Book> books = const []})
      : _books = List.of(books),
        _bookCounter = books.length;

  final List<Book> _books;
  final List<Loan> _loans = [];
  int _bookCounter;
  int _loanCounter = 0;

  final _bookCtrl = StreamController<List<Book>>.broadcast();
  final _loanCtrl = StreamController<List<Loan>>.broadcast();

  void _emit() {
    _bookCtrl.add(List.unmodifiable(_books));
    _loanCtrl.add(List.unmodifiable(_loans));
  }

  int _bookIndex(String id) => _books.indexWhere((b) => b.id == id);
  int _loanIndex(String id) => _loans.indexWhere((l) => l.id == id);

  @override
  Stream<List<Book>> watchBooks() async* {
    yield List.unmodifiable(_books);
    yield* _bookCtrl.stream;
  }

  @override
  Stream<List<Loan>> watchLoans() async* {
    yield List.unmodifiable(_loans);
    yield* _loanCtrl.stream;
  }

  @override
  Future<Book> addBook(Book draft) async {
    _bookCounter++;
    final book = draft.copyWith(id: bookIdFor(_bookCounter));
    _books.add(book);
    _emit();
    return book;
  }

  @override
  Future<void> updateBook(Book book) async {
    final i = _bookIndex(book.id);
    if (i == -1) throw const LibraryException('Book not found.');
    _books[i] = Book(
      id: book.id,
      title: book.title,
      author: book.author,
      genre: book.genre,
      year: book.year,
      isbn: book.isbn,
      description: book.description,
      activeLoanId: _books[i].activeLoanId,
    );
    _emit();
  }

  @override
  Future<void> deleteBook(String bookId) async {
    final i = _bookIndex(bookId);
    if (i == -1) return;
    if (_books[i].activeLoanId != null) {
      throw const LibraryException(
          'This book is currently borrowed. Return it before deleting.');
    }
    _books.removeAt(i);
    _emit();
  }

  @override
  Future<Loan> borrow({
    required String bookId,
    required String memberId,
    int days = 14,
  }) async {
    final i = _bookIndex(bookId);
    if (i == -1) throw const LibraryException('Book not found.');
    if (_books[i].activeLoanId != null) {
      throw const LibraryException('This book is already borrowed.');
    }
    _loanCounter++;
    final now = DateTime.now();
    final loan = Loan(
      id: loanIdFor(_loanCounter),
      bookId: bookId,
      bookTitle: _books[i].title,
      memberId: memberId.trim().toUpperCase(),
      borrowedAt: now,
      dueAt: now.add(Duration(days: days)),
    );
    _loans.add(loan);
    _books[i] = _books[i].withActiveLoan(loan.id);
    _emit();
    return loan;
  }

  @override
  Future<void> returnBook(String loanId) async {
    final i = _loanIndex(loanId);
    if (i == -1) throw const LibraryException('Loan not found.');
    if (!_loans[i].isActive) return;
    _loans[i] = _loans[i].copyWith(returnedAt: DateTime.now());
    final b = _bookIndex(_loans[i].bookId);
    if (b != -1) _books[b] = _books[b].withActiveLoan(null);
    _emit();
  }

  @override
  Future<void> renewLoan(String loanId, {int days = 7}) async {
    final i = _loanIndex(loanId);
    if (i == -1) throw const LibraryException('Loan not found.');
    if (!_loans[i].isActive) {
      throw const LibraryException('This loan was already returned.');
    }
    _loans[i] = _loans[i].copyWith(
      dueAt: _loans[i].dueAt.add(Duration(days: days)),
    );
    _emit();
  }

  @override
  Future<void> deleteLoan(String loanId) async {
    final i = _loanIndex(loanId);
    if (i == -1) return;
    if (_loans[i].isActive) {
      throw const LibraryException(
          'Return the book first. Only returned loans can be deleted.');
    }
    _loans.removeAt(i);
    _emit();
  }

  @override
  Future<void> seedBooks(List<Book> books) async {
    for (final b in books) {
      if (_bookIndex(b.id) == -1) _books.add(b);
    }
    if (_bookCounter < books.length) _bookCounter = books.length;
    _emit();
  }
}
