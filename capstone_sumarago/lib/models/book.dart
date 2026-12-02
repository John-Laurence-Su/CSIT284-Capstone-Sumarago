class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.genre,
    required this.year,
    this.isbn,
    this.description = '',
    this.activeLoanId,
  });

  /// e.g. BK-001. Empty for a book that has not been saved yet.
  final String id;
  final String title;
  final String author;
  final String genre;
  final int year;
  final String? isbn;
  final String description;

  /// ID of the loan currently holding this book, or null if it is available.
  final String? activeLoanId;

  bool get isAvailable => activeLoanId == null;

  Book copyWith({
    String? id,
    String? title,
    String? author,
    String? genre,
    int? year,
    String? isbn,
    String? description,
  }) =>
      Book(
        id: id ?? this.id,
        title: title ?? this.title,
        author: author ?? this.author,
        genre: genre ?? this.genre,
        year: year ?? this.year,
        isbn: isbn ?? this.isbn,
        description: description ?? this.description,
        activeLoanId: activeLoanId,
      );

  /// Returns a copy with [loanId] set (or cleared when null).
  Book withActiveLoan(String? loanId) => Book(
        id: id,
        title: title,
        author: author,
        genre: genre,
        year: year,
        isbn: isbn,
        description: description,
        activeLoanId: loanId,
      );
}
