import 'package:flutter/material.dart';

import 'package:capstone_sumarago/repositories/library_repository.dart';
import 'package:capstone_sumarago/screens/home_screen.dart';
import 'package:capstone_sumarago/screens/identify_screen.dart';
import 'package:capstone_sumarago/services/library_scope.dart';
import 'package:capstone_sumarago/services/library_service.dart';
import 'package:capstone_sumarago/services/session_scope.dart';
import 'package:capstone_sumarago/services/session_service.dart';

class BookTrackerApp extends StatefulWidget {
  const BookTrackerApp({super.key, required this.repository, this.session});

  final LibraryRepository repository;

  /// Leave null in the real app. Tests can pass a ready-made session.
  final SessionService? session;

  @override
  State<BookTrackerApp> createState() => _BookTrackerAppState();
}

class _BookTrackerAppState extends State<BookTrackerApp> {
  late final LibraryService _service = LibraryService(widget.repository);
  late final SessionService _session = widget.session ?? SessionService();

  @override
  void initState() {
    super.initState();
    _session.load();
  }

  @override
  void dispose() {
    _service.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LibraryScope(
      service: _service,
      child: SessionScope(
        session: _session,
        child: MaterialApp(
          title: 'Book Borrowing Tracker',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorSchemeSeed: Colors.indigo,
            useMaterial3: true,
          ),
          home: ListenableBuilder(
            listenable: _session,
            builder: (context, _) {
              if (!_session.loaded) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              return _session.isSignedIn
                  ? const HomeScreen()
                  : const IdentifyScreen();
            },
          ),
        ),
      ),
    );
  }
}
