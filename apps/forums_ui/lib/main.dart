import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_service/firebase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'app.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/bloc/auth_event.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthService>(
          create: (_) => FirebaseAuthService(),
        ),
        RepositoryProvider<TopicRepository>(
          create: (_) => FirestoreTopicRepository(),
        ),
        RepositoryProvider<ReplyRepository>(
          create: (_) => FirestoreReplyRepository(),
        ),
      ],
      child: BlocProvider(
        create: (context) => AuthBloc(
          authService: context.read<AuthService>(),
        )..add(AuthStarted()),
        child: const ForumsApp(),
      ),
    ),
  );
}
