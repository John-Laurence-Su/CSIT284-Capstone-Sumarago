import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:capstone_sumarago/app.dart';
import 'package:capstone_sumarago/data/dummy_data.dart';
import 'package:capstone_sumarago/models/book.dart';
import 'package:capstone_sumarago/repositories/in_memory_library_repository.dart';
import 'package:capstone_sumarago/repositories/library_repository.dart';
import 'package:capstone_sumarago/services/library_service.dart';
import 'package:capstone_sumarago/services/session_service.dart';

Book _draft() => const Book(
      id: '',
      title: 'New Book',
      author: 'Some Author',
      genre: 'Test',
      year: 2020,
    );

void main() {
  testWidgets('signed-in user sees the book list', (tester) async {
    await tester.pumpWidget(
      BookTrackerApp(
        repository: InMemoryLibraryRepository(books: sampleBooks),
        session: SessionService.signedIn(name: 'Test User', memberId: 'm-1'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Noli Me Tangere'), findsOneWidget);
  });

  testWidgets('name and ID screen lets the user in without a password',
      (tester) async {
    await tester.pumpWidget(
      BookTrackerApp(
        repository: InMemoryLibraryRepository(books: sampleBooks),
        session: SessionService(), // not signed in yet
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Test User');
    await tester.enterText(find.byType(TextFormField).at(1), 'm-1001');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Noli Me Tangere'), findsOneWidget);
  });

  group('CRUD', () {
    late InMemoryLibraryRepository repo;

    setUp(() => repo = InMemoryLibraryRepository(books: sampleBooks));

    test('create assigns the next book ID', () async {
      final added = await repo.addBook(_draft());
      expect(added.id, 'BK-013');
      final books = await repo.watchBooks().first;
      expect(books.length, 13);
    });

    test('update changes fields but keeps loan state', () async {
      await repo.borrow(bookId: 'BK-001', memberId: 'm-1');
      final book =
          (await repo.watchBooks().first).firstWhere((b) => b.id == 'BK-001');
      await repo.updateBook(book.copyWith(title: 'Edited'));
      final after =
          (await repo.watchBooks().first).firstWhere((b) => b.id == 'BK-001');
      expect(after.title, 'Edited');
      expect(after.isAvailable, false);
    });

    test('borrow, renew, return, delete loan', () async {
      final loan = await repo.borrow(bookId: 'BK-002', memberId: ' m-9 ');
      expect(loan.id, 'LN-0001');
      expect(loan.memberId, 'M-9');

      expect(
        () => repo.borrow(bookId: 'BK-002', memberId: 'M-2'),
        throwsA(isA<LibraryException>()),
      );

      await repo.renewLoan(loan.id);
      var loans = await repo.watchLoans().first;
      expect(loans.single.dueAt.isAfter(loan.dueAt), true);

      expect(() => repo.deleteLoan(loan.id), throwsA(isA<LibraryException>()));

      await repo.returnBook(loan.id);
      await repo.deleteLoan(loan.id);
      loans = await repo.watchLoans().first;
      expect(loans, isEmpty);
    });

    test('cannot delete a borrowed book', () async {
      await repo.borrow(bookId: 'BK-003', memberId: 'M-1');
      expect(
          () => repo.deleteBook('BK-003'), throwsA(isA<LibraryException>()));
    });

    test('delete removes a book', () async {
      await repo.deleteBook('BK-004');
      final books = await repo.watchBooks().first;
      expect(books.any((b) => b.id == 'BK-004'), false);
    });
  });

  test('service search finds by author and id', () async {
    final service =
        LibraryService(InMemoryLibraryRepository(books: sampleBooks));
    await Future<void>.delayed(Duration.zero);
    expect(service.searchBooks('rizal').length, 2);
    expect(service.searchBooks('BK-007').single.title, 'Dune');
    service.dispose();
  });
}
