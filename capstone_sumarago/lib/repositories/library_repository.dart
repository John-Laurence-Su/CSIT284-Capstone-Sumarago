import 'package:capstone_sumarago/models/book.dart';
import 'package:capstone_sumarago/models/loan.dart';

/// A rule of the app was broken (e.g. deleting a borrowed book).
class LibraryException implements Exception {
  const LibraryException(this.message);
  final String message;

  @override
  String toString() => message;
}

String bookIdFor(int n) => 'BK-${n.toString().padLeft(3, '0')}';
String loanIdFor(int n) => 'LN-${n.toString().padLeft(4, '0')}';

/// Storage contract. Firestore implements it for the real app,
/// the in-memory version is used for tests.
abstract class LibraryRepository {
  // ---- Read (live streams) ----
  Stream<List<Book>> watchBooks();
  Stream<List<Loan>> watchLoans();

  // ---- Books: Create / Update / Delete ----
  /// Saves a new book. The ID on [draft] is ignored; a new BK-xxx is assigned.
  Future<Book> addBook(Book draft);

  /// Updates title, author, genre, year, ISBN and description.
  Future<void> updateBook(Book book);

  /// Throws [LibraryException] if the book is currently borrowed.
  Future<void> deleteBook(String bookId);

  // ---- Loans: Create / Update / Delete ----
  /// Throws [LibraryException] if the book is already borrowed.
  Future<Loan> borrow({
    required String bookId,
    required String memberId,
    int days = 14,
  });

  Future<void> returnBook(String loanId);

  /// Pushes the due date back by [days]. Only for active loans.
  Future<void> renewLoan(String loanId, {int days = 7});

  /// Removes a returned loan from history. Active loans cannot be deleted.
  Future<void> deleteLoan(String loanId);

  /// Adds starter books (skips IDs that already exist).
  Future<void> seedBooks(List<Book> books);
}
