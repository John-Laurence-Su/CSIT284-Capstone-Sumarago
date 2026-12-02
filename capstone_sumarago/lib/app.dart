import 'package:flutter/material.dart';

import 'repositories/library_repository.dart';
import 'screens/home_screen.dart';
import 'services/library_scope.dart';
import 'services/library_service.dart';

class BookTrackerApp extends StatefulWidget {
  const BookTrackerApp({super.key, required this.repository});

  final LibraryRepository repository;

  @override
  State<BookTrackerApp> createState() => _BookTrackerAppState();
}

class _BookTrackerAppState extends State<BookTrackerApp> {
  late final LibraryService _service = LibraryService(widget.repository);

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LibraryScope(
      service: _service,
      child: MaterialApp(
        title: 'Book Borrowing Tracker',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: Colors.indigo,
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
