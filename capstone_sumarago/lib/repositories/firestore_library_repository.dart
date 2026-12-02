import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:capstone_sumarago/models/book.dart';
import 'package:capstone_sumarago/models/loan.dart';
import 'library_repository.dart';

/// Firestore layout:
///   books/{BK-001}   title, author, genre, year, isbn, description, activeLoanId
///   loans/{LN-0001}  bookId, bookTitle, memberId, borrowedAt, dueAt, returnedAt
///   meta/counters    book (int), loan (int)  -> used to generate BK-xxx / LN-xxxx
class FirestoreLibraryRepository implements LibraryRepository {
  FirestoreLibraryRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _books =>
      _db.collection('books');
  CollectionReference<Map<String, dynamic>> get _loans =>
      _db.collection('loans');
  DocumentReference<Map<String, dynamic>> get _counters =>
      _db.collection('meta').doc('counters');

  // ---------------- mapping ----------------

  Book _bookFrom(String id, Map<String, dynamic> m) => Book(
        id: id,
        title: (m['title'] as String?) ?? '',
        author: (m['author'] as String?) ?? '',
        genre: (m['genre'] as String?) ?? '',
        year: (m['year'] as num?)?.toInt() ?? 0,
        isbn: m['isbn'] as String?,
        description: (m['description'] as String?) ?? '',
        activeLoanId: m['activeLoanId'] as String?,
      );

  Map<String, dynamic> _bookEditableMap(Book b) => {
        'title': b.title,
        'author': b.author,
        'genre': b.genre,
        'year': b.year,
        'isbn': b.isbn,
        'description': b.description,
      };

  Loan _loanFrom(String id, Map<String, dynamic> m) => Loan(
        id: id,
        bookId: (m['bookId'] as String?) ?? '',
        bookTitle: (m['bookTitle'] as String?) ?? '',
        memberId: (m['memberId'] as String?) ?? '',
        borrowedAt: (m['borrowedAt'] as Timestamp).toDate(),
        dueAt: (m['dueAt'] as Timestamp).toDate(),
        returnedAt: (m['returnedAt'] as Timestamp?)?.toDate(),
      );

  Map<String, dynamic> _loanMap(Loan l) => {
        'bookId': l.bookId,
        'bookTitle': l.bookTitle,
        'memberId': l.memberId,
        'borrowedAt': Timestamp.fromDate(l.borrowedAt),
        'dueAt': Timestamp.fromDate(l.dueAt),
        'returnedAt':
            l.returnedAt == null ? null : Timestamp.fromDate(l.returnedAt!),
      };

  // ---------------- READ ----------------

  @override
  Stream<List<Book>> watchBooks() => _books
      .orderBy(FieldPath.documentId)
      .snapshots()
      .map((s) => s.docs.map((d) => _bookFrom(d.id, d.data())).toList());

  @override
  Stream<List<Loan>> watchLoans() => _loans
      .orderBy('borrowedAt')
      .snapshots()
      .map((s) => s.docs.map((d) => _loanFrom(d.id, d.data())).toList());

  // ---------------- BOOKS ----------------

  @override
  Future<Book> addBook(Book draft) async {
    return _db.runTransaction<Book>((tx) async {
      final counter = await tx.get(_counters);
      final next = ((counter.data()?['book'] as num?)?.toInt() ?? 0) + 1;
      final id = bookIdFor(next);
      final book = draft.copyWith(id: id);
      tx.set(_counters, {'book': next}, SetOptions(merge: true));
      tx.set(_books.doc(id), {
        ..._bookEditableMap(book),
        'activeLoanId': null,
      });
      return book;
    });
  }

  @override
  Future<void> updateBook(Book book) async {
    // Only editable fields are written, so a concurrent borrow/return
    // (activeLoanId) is never overwritten by an edit.
    await _books.doc(book.id).update(_bookEditableMap(book));
  }

  @override
  Future<void> deleteBook(String bookId) async {
    await _db.runTransaction<void>((tx) async {
      final ref = _books.doc(bookId);
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      if (snap.data()?['activeLoanId'] != null) {
        throw const LibraryException(
            'This book is currently borrowed. Return it before deleting.');
      }
      tx.delete(ref);
    });
  }

  // ---------------- LOANS ----------------

  @override
  Future<Loan> borrow({
    required String bookId,
    required String memberId,
    int days = 14,
  }) async {
    return _db.runTransaction<Loan>((tx) async {
      final bookRef = _books.doc(bookId);
      final bookSnap = await tx.get(bookRef);
      if (!bookSnap.exists) {
        throw const LibraryException('Book not found.');
      }
      if (bookSnap.data()?['activeLoanId'] != null) {
        throw const LibraryException('This book is already borrowed.');
      }
      final counter = await tx.get(_counters);
      final next = ((counter.data()?['loan'] as num?)?.toInt() ?? 0) + 1;
      final now = DateTime.now();
      final loan = Loan(
        id: loanIdFor(next),
        bookId: bookId,
        bookTitle: (bookSnap.data()?['title'] as String?) ?? '',
        memberId: memberId.trim().toUpperCase(),
        borrowedAt: now,
        dueAt: now.add(Duration(days: days)),
      );
      tx.set(_counters, {'loan': next}, SetOptions(merge: true));
      tx.set(_loans.doc(loan.id), _loanMap(loan));
      tx.update(bookRef, {'activeLoanId': loan.id});
      return loan;
    });
  }

  @override
  Future<void> returnBook(String loanId) async {
    await _db.runTransaction<void>((tx) async {
      final loanRef = _loans.doc(loanId);
      final loanSnap = await tx.get(loanRef);
      if (!loanSnap.exists) {
        throw const LibraryException('Loan not found.');
      }
      final data = loanSnap.data()!;
      if (data['returnedAt'] != null) return; // already returned
      tx.update(loanRef, {'returnedAt': Timestamp.now()});
      final bookId = data['bookId'] as String?;
      if (bookId != null && bookId.isNotEmpty) {
        tx.update(_books.doc(bookId), {'activeLoanId': null});
      }
    });
  }

  @override
  Future<void> renewLoan(String loanId, {int days = 7}) async {
    await _db.runTransaction<void>((tx) async {
      final ref = _loans.doc(loanId);
      final snap = await tx.get(ref);
      if (!snap.exists) throw const LibraryException('Loan not found.');
      final data = snap.data()!;
      if (data['returnedAt'] != null) {
        throw const LibraryException('This loan was already returned.');
      }
      final due = (data['dueAt'] as Timestamp).toDate();
      tx.update(ref, {'dueAt': Timestamp.fromDate(due.add(Duration(days: days)))});
    });
  }

  @override
  Future<void> deleteLoan(String loanId) async {
    await _db.runTransaction<void>((tx) async {
      final ref = _loans.doc(loanId);
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      if (snap.data()?['returnedAt'] == null) {
        throw const LibraryException(
            'Return the book first. Only returned loans can be deleted.');
      }
      tx.delete(ref);
    });
  }

  // ---------------- SEED ----------------

  @override
  Future<void> seedBooks(List<Book> books) async {
    final batch = _db.batch();
    for (final b in books) {
      batch.set(
        _books.doc(b.id),
        {..._bookEditableMap(b), 'activeLoanId': null},
        SetOptions(merge: true),
      );
    }
    batch.set(_counters, {'book': books.length}, SetOptions(merge: true));
    await batch.commit();
  }
}
