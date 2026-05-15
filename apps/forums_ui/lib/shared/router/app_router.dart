import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_service/firebase_service.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/auth/bloc/auth_state.dart';
import '../../features/auth/views/login_page.dart';
import '../../features/auth/views/signup_page.dart';
import '../../features/topics/bloc/topics_bloc.dart';
import '../../features/topics/bloc/topics_event.dart';
import '../../features/topics/views/topics_page.dart';
import '../../features/topics/views/create_topic_page.dart';
import '../../features/replies/bloc/replies_bloc.dart';
import '../../features/replies/bloc/replies_event.dart';
import '../../features/replies/views/topic_detail_page.dart';

final appRouter = GoRouter(
  initialLocation: '/topics',
  redirect: (context, state) {
    final authState = context.read<AuthBloc>().state;
    final isAuthenticated = authState.status == AuthStatus.authenticated;
    final isAuthRoute = state.matchedLocation == '/login' ||
        state.matchedLocation == '/signup';

    if (!isAuthenticated && !isAuthRoute) return '/login';
    if (isAuthenticated && isAuthRoute) return '/topics';
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
    GoRoute(path: '/signup', builder: (_, __) => const SignupPage()),
    ShellRoute(
      builder: (context, state, child) {
        return BlocProvider(
          create: (context) => TopicsBloc(
            topicRepository: context.read<TopicRepository>(),
            authService: context.read<AuthService>(),
          )..add(TopicsSubscribed()),
          child: child,
        );
      },
      routes: [
        GoRoute(
          path: '/topics',
          builder: (_, __) => const TopicsPage(),
          routes: [
            GoRoute(
              path: 'create',
              builder: (_, __) => const CreateTopicPage(),
            ),
            GoRoute(
              path: ':topicId',
              builder: (context, state) {
                final topicId = state.pathParameters['topicId']!;
                final topic = state.extra as Topic;
                return BlocProvider(
                  create: (context) => RepliesBloc(
                    replyRepository: context.read<ReplyRepository>(),
                    topicRepository: context.read<TopicRepository>(),
                    authService: context.read<AuthService>(),
                  )..add(RepliesSubscribed(topicId)),
                  child: TopicDetailPage(topicId: topicId, topic: topic),
                );
              },
            ),
          ],
        ),
      ],
    ),
  ],
);
