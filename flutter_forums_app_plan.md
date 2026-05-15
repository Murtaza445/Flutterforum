# Flutter Forums App — Complete Implementation Plan
**Assignment #2 | Software for Mobile Devices (FAST)**

---

## Overview

Build a modular Flutter Forums app with:
- Firebase Firestore for data storage
- Firebase Authentication (Email/Password)
- BloC architecture for state management
- A **local Flutter package** for all Firebase logic
- Mockito-based unit tests
- Material Design UI with loaders, validation, and implicit animations

---

## Project Structure

```
forums_app/                          ← Root workspace (Flutter monorepo)
├── apps/
│   └── forums_ui/                   ← Main Flutter app
│       ├── lib/
│       │   ├── main.dart
│       │   ├── app.dart
│       │   ├── features/
│       │   │   ├── auth/
│       │   │   │   ├── bloc/
│       │   │   │   │   ├── auth_bloc.dart
│       │   │   │   │   ├── auth_event.dart
│       │   │   │   │   └── auth_state.dart
│       │   │   │   ├── views/
│       │   │   │   │   ├── login_page.dart
│       │   │   │   │   └── signup_page.dart
│       │   │   │   └── widgets/
│       │   │   │       ├── auth_form.dart
│       │   │   │       └── auth_text_field.dart
│       │   │   ├── topics/
│       │   │   │   ├── bloc/
│       │   │   │   │   ├── topics_bloc.dart
│       │   │   │   │   ├── topics_event.dart
│       │   │   │   │   └── topics_state.dart
│       │   │   │   ├── views/
│       │   │   │   │   ├── topics_page.dart
│       │   │   │   │   └── create_topic_page.dart
│       │   │   │   └── widgets/
│       │   │   │       ├── topic_card.dart
│       │   │   │       └── topic_list.dart
│       │   │   └── replies/
│       │   │       ├── bloc/
│       │   │       │   ├── replies_bloc.dart
│       │   │       │   ├── replies_event.dart
│       │   │       │   └── replies_state.dart
│       │   │       ├── views/
│       │   │       │   └── topic_detail_page.dart
│       │   │       └── widgets/
│       │   │           ├── reply_card.dart
│       │   │           └── reply_input.dart
│       │   └── shared/
│       │       ├── widgets/
│       │       │   ├── loading_overlay.dart
│       │       │   └── error_snackbar.dart
│       │       └── router/
│       │           └── app_router.dart
│       ├── test/
│       │   └── (widget tests here)
│       └── pubspec.yaml
│
└── packages/
    └── firebase_service/            ← Local Flutter package (Firebase Auth + Firestore)
        ├── lib/
        │   ├── firebase_service.dart        ← barrel export
        │   ├── src/
        │   │   ├── auth/
        │   │   │   ├── firebase_auth_service.dart
        │   │   │   └── auth_user.dart
        │   │   ├── firestore/
        │   │   │   ├── firestore_service.dart
        │   │   │   ├── topic_repository.dart
        │   │   │   └── reply_repository.dart
        │   │   └── models/
        │   │       ├── topic.dart
        │   │       └── reply.dart
        ├── test/
        │   ├── auth/
        │   │   └── firebase_auth_service_test.dart
        │   └── firestore/
        │       ├── topic_repository_test.dart
        │       └── reply_repository_test.dart
        └── pubspec.yaml
```

---

## Step 1 — Workspace & Package Setup

### 1.1 Create root workspace

```
flutter create --template=app apps/forums_ui
cd packages && flutter create --template=package firebase_service
```

### 1.2 `packages/firebase_service/pubspec.yaml`

```yaml
name: firebase_service
description: Local package for Firebase Auth and Firestore logic.
version: 0.0.1

environment:
  sdk: ">=3.0.0 <4.0.0"
  flutter: ">=3.10.0"

dependencies:
  flutter:
    sdk: flutter
  firebase_core: ^3.3.0
  firebase_auth: ^5.1.4
  cloud_firestore: ^5.2.1

dev_dependencies:
  flutter_test:
    sdk: flutter
  mockito: ^5.4.4
  build_runner: ^2.4.11
```

### 1.3 `apps/forums_ui/pubspec.yaml`

```yaml
name: forums_ui
description: Forums Flutter App

environment:
  sdk: ">=3.0.0 <4.0.0"
  flutter: ">=3.10.0"

dependencies:
  flutter:
    sdk: flutter
  firebase_core: ^3.3.0
  firebase_auth: ^5.1.4
  cloud_firestore: ^5.2.1
  flutter_bloc: ^8.1.6
  equatable: ^2.0.5
  go_router: ^14.2.7
  intl: ^0.19.0
  firebase_service:
    path: ../../packages/firebase_service

dev_dependencies:
  flutter_test:
    sdk: flutter
  bloc_test: ^9.1.7
  mockito: ^5.4.4
  build_runner: ^2.4.11
```

---

## Step 2 — Firebase Setup

1. Create a Firebase project at https://console.firebase.google.com
2. Add an Android app (package: `com.example.forums_ui`) and an iOS app
3. Download `google-services.json` → place at `apps/forums_ui/android/app/google-services.json`
4. Download `GoogleService-Info.plist` → place at `apps/forums_ui/ios/Runner/GoogleService-Info.plist`
5. Enable **Email/Password** sign-in under Authentication → Sign-in method
6. Create a **Firestore** database in **test mode** (update security rules before production)

### Firestore Security Rules

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /topics/{topicId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null;
      allow update, delete: if request.auth != null && resource.data.authorId == request.auth.uid;

      match /replies/{replyId} {
        allow read: if request.auth != null;
        allow create: if request.auth != null;
        allow update, delete: if request.auth != null && resource.data.authorId == request.auth.uid;
      }
    }
  }
}
```

### Firestore Data Schema

```
topics (collection)
  └── {topicId} (document)
        title: String
        body: String
        authorId: String
        authorName: String
        createdAt: Timestamp
        replyCount: int

        replies (sub-collection)
          └── {replyId} (document)
                body: String
                authorId: String
                authorName: String
                createdAt: Timestamp
```

---

## Step 3 — Local Package: `firebase_service`

### 3.1 Models

**`lib/src/models/topic.dart`**
```dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Topic {
  final String id;
  final String title;
  final String body;
  final String authorId;
  final String authorName;
  final DateTime createdAt;
  final int replyCount;

  const Topic({
    required this.id,
    required this.title,
    required this.body,
    required this.authorId,
    required this.authorName,
    required this.createdAt,
    required this.replyCount,
  });

  factory Topic.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Topic(
      id: doc.id,
      title: data['title'] as String,
      body: data['body'] as String,
      authorId: data['authorId'] as String,
      authorName: data['authorName'] as String,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      replyCount: (data['replyCount'] as int?) ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'title': title,
    'body': body,
    'authorId': authorId,
    'authorName': authorName,
    'createdAt': Timestamp.fromDate(createdAt),
    'replyCount': replyCount,
  };
}
```

**`lib/src/models/reply.dart`**
```dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Reply {
  final String id;
  final String body;
  final String authorId;
  final String authorName;
  final DateTime createdAt;

  const Reply({
    required this.id,
    required this.body,
    required this.authorId,
    required this.authorName,
    required this.createdAt,
  });

  factory Reply.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Reply(
      id: doc.id,
      body: data['body'] as String,
      authorId: data['authorId'] as String,
      authorName: data['authorName'] as String,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'body': body,
    'authorId': authorId,
    'authorName': authorName,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}
```

### 3.2 Auth Model

**`lib/src/auth/auth_user.dart`**
```dart
class AuthUser {
  final String uid;
  final String email;
  final String displayName;

  const AuthUser({
    required this.uid,
    required this.email,
    required this.displayName,
  });
}
```

### 3.3 Auth Service

**`lib/src/auth/firebase_auth_service.dart`**
```dart
import 'package:firebase_auth/firebase_auth.dart';
import '../auth/auth_user.dart';

abstract class AuthService {
  Stream<AuthUser?> get authStateChanges;
  Future<AuthUser> signIn({required String email, required String password});
  Future<AuthUser> signUp({required String email, required String password, required String displayName});
  Future<void> signOut();
  AuthUser? get currentUser;
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? firebaseAuth})
      : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseAuth _firebaseAuth;

  @override
  Stream<AuthUser?> get authStateChanges =>
      _firebaseAuth.authStateChanges().map(_mapUser);

  @override
  AuthUser? get currentUser => _mapUser(_firebaseAuth.currentUser);

  AuthUser? _mapUser(User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? user.email?.split('@').first ?? 'User',
    );
  }

  @override
  Future<AuthUser> signIn({required String email, required String password}) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return _mapUser(credential.user)!;
    } on FirebaseAuthException catch (e) {
      throw _mapAuthException(e);
    }
  }

  @override
  Future<AuthUser> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await credential.user?.updateDisplayName(displayName.trim());
      await credential.user?.reload();
      return _mapUser(_firebaseAuth.currentUser)!;
    } on FirebaseAuthException catch (e) {
      throw _mapAuthException(e);
    }
  }

  @override
  Future<void> signOut() => _firebaseAuth.signOut();

  Exception _mapAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return Exception('No user found with this email.');
      case 'wrong-password':
        return Exception('Incorrect password.');
      case 'email-already-in-use':
        return Exception('An account already exists for this email.');
      case 'weak-password':
        return Exception('Password must be at least 6 characters.');
      case 'invalid-email':
        return Exception('Please enter a valid email address.');
      default:
        return Exception(e.message ?? 'Authentication failed.');
    }
  }
}
```

### 3.4 Topic Repository

**`lib/src/firestore/topic_repository.dart`**
```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/topic.dart';

abstract class TopicRepository {
  Stream<List<Topic>> getTopics();
  Future<void> createTopic({required Topic topic});
  Future<void> incrementReplyCount(String topicId);
}

class FirestoreTopicRepository implements TopicRepository {
  FirestoreTopicRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  CollectionReference get _topics => _firestore.collection('topics');

  @override
  Stream<List<Topic>> getTopics() {
    return _topics
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Topic.fromFirestore).toList());
  }

  @override
  Future<void> createTopic({required Topic topic}) async {
    await _topics.add(topic.toFirestore());
  }

  @override
  Future<void> incrementReplyCount(String topicId) async {
    await _topics.doc(topicId).update({
      'replyCount': FieldValue.increment(1),
    });
  }
}
```

### 3.5 Reply Repository

**`lib/src/firestore/reply_repository.dart`**
```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/reply.dart';

abstract class ReplyRepository {
  Stream<List<Reply>> getReplies(String topicId);
  Future<void> addReply({required String topicId, required Reply reply});
}

class FirestoreReplyRepository implements ReplyRepository {
  FirestoreReplyRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference _replies(String topicId) =>
      _firestore.collection('topics').doc(topicId).collection('replies');

  @override
  Stream<List<Reply>> getReplies(String topicId) {
    return _replies(topicId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(Reply.fromFirestore).toList());
  }

  @override
  Future<void> addReply({required String topicId, required Reply reply}) async {
    await _replies(topicId).add(reply.toFirestore());
  }
}
```

### 3.6 Barrel Export

**`lib/firebase_service.dart`**
```dart
export 'src/auth/auth_user.dart';
export 'src/auth/firebase_auth_service.dart';
export 'src/models/topic.dart';
export 'src/models/reply.dart';
export 'src/firestore/topic_repository.dart';
export 'src/firestore/reply_repository.dart';
```

---

## Step 4 — Main App Bootstrap

**`apps/forums_ui/lib/main.dart`**
```dart
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_service/firebase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'app.dart';
import 'features/auth/bloc/auth_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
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
```

---

## Step 5 — Auth BloC

**`features/auth/bloc/auth_event.dart`**
```dart
import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override List<Object?> get props => [];
}

class AuthStarted extends AuthEvent {}

class AuthLoginRequested extends AuthEvent {
  final String email;
  final String password;
  const AuthLoginRequested({required this.email, required this.password});
  @override List<Object?> get props => [email, password];
}

class AuthSignUpRequested extends AuthEvent {
  final String email;
  final String password;
  final String displayName;
  const AuthSignUpRequested({
    required this.email,
    required this.password,
    required this.displayName,
  });
  @override List<Object?> get props => [email, password, displayName];
}

class AuthLogoutRequested extends AuthEvent {}
```

**`features/auth/bloc/auth_state.dart`**
```dart
import 'package:equatable/equatable.dart';
import 'package:firebase_service/firebase_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState extends Equatable {
  final AuthStatus status;
  final AuthUser? user;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    bool? isLoading,
    String? errorMessage,
  }) => AuthState(
    status: status ?? this.status,
    user: user ?? this.user,
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage,
  );

  @override List<Object?> get props => [status, user, isLoading, errorMessage];
}
```

**`features/auth/bloc/auth_bloc.dart`**
```dart
import 'dart:async';
import 'package:firebase_service/firebase_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthService authService})
      : _authService = authService,
        super(const AuthState()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLogin);
    on<AuthSignUpRequested>(_onSignUp);
    on<AuthLogoutRequested>(_onLogout);

    _authSubscription = _authService.authStateChanges.listen((user) {
      if (user != null) {
        emit(state.copyWith(status: AuthStatus.authenticated, user: user));
      } else {
        emit(state.copyWith(status: AuthStatus.unauthenticated));
      }
    });
  }

  final AuthService _authService;
  late final StreamSubscription _authSubscription;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    // Stream handles state, nothing extra needed
  }

  Future<void> _onLogin(AuthLoginRequested event, Emitter<AuthState> emit) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await _authService.signIn(email: event.email, password: event.password);
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onSignUp(AuthSignUpRequested event, Emitter<AuthState> emit) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await _authService.signUp(
        email: event.email,
        password: event.password,
        displayName: event.displayName,
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onLogout(AuthLogoutRequested event, Emitter<AuthState> emit) async {
    await _authService.signOut();
  }

  @override
  Future<void> close() {
    _authSubscription.cancel();
    return super.close();
  }
}
```

---

## Step 6 — Topics BloC

**`features/topics/bloc/topics_event.dart`**
```dart
import 'package:equatable/equatable.dart';
import 'package:firebase_service/firebase_service.dart';

abstract class TopicsEvent extends Equatable {
  const TopicsEvent();
  @override List<Object?> get props => [];
}

class TopicsSubscribed extends TopicsEvent {}

class TopicCreateRequested extends TopicsEvent {
  final String title;
  final String body;
  const TopicCreateRequested({required this.title, required this.body});
  @override List<Object?> get props => [title, body];
}

class TopicsUpdated extends TopicsEvent {
  final List<Topic> topics;
  const TopicsUpdated(this.topics);
  @override List<Object?> get props => [topics];
}
```

**`features/topics/bloc/topics_state.dart`**
```dart
import 'package:equatable/equatable.dart';
import 'package:firebase_service/firebase_service.dart';

enum TopicsStatus { initial, loading, success, failure }

class TopicsState extends Equatable {
  final TopicsStatus status;
  final List<Topic> topics;
  final bool isCreating;
  final String? errorMessage;

  const TopicsState({
    this.status = TopicsStatus.initial,
    this.topics = const [],
    this.isCreating = false,
    this.errorMessage,
  });

  TopicsState copyWith({
    TopicsStatus? status,
    List<Topic>? topics,
    bool? isCreating,
    String? errorMessage,
  }) => TopicsState(
    status: status ?? this.status,
    topics: topics ?? this.topics,
    isCreating: isCreating ?? this.isCreating,
    errorMessage: errorMessage,
  );

  @override List<Object?> get props => [status, topics, isCreating, errorMessage];
}
```

**`features/topics/bloc/topics_bloc.dart`**
```dart
import 'dart:async';
import 'package:firebase_service/firebase_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'topics_event.dart';
import 'topics_state.dart';

class TopicsBloc extends Bloc<TopicsEvent, TopicsState> {
  TopicsBloc({
    required TopicRepository topicRepository,
    required AuthService authService,
  })  : _topicRepository = topicRepository,
        _authService = authService,
        super(const TopicsState()) {
    on<TopicsSubscribed>(_onSubscribed);
    on<TopicCreateRequested>(_onCreate);
    on<TopicsUpdated>(_onUpdated);
  }

  final TopicRepository _topicRepository;
  final AuthService _authService;
  StreamSubscription? _topicsSubscription;

  void _onSubscribed(TopicsSubscribed event, Emitter<TopicsState> emit) {
    emit(state.copyWith(status: TopicsStatus.loading));
    _topicsSubscription?.cancel();
    _topicsSubscription = _topicRepository.getTopics().listen(
      (topics) => add(TopicsUpdated(topics)),
      onError: (e) => emit(state.copyWith(
        status: TopicsStatus.failure,
        errorMessage: e.toString(),
      )),
    );
  }

  void _onUpdated(TopicsUpdated event, Emitter<TopicsState> emit) {
    emit(state.copyWith(status: TopicsStatus.success, topics: event.topics));
  }

  Future<void> _onCreate(TopicCreateRequested event, Emitter<TopicsState> emit) async {
    emit(state.copyWith(isCreating: true, errorMessage: null));
    try {
      final user = _authService.currentUser!;
      final topic = Topic(
        id: '',
        title: event.title.trim(),
        body: event.body.trim(),
        authorId: user.uid,
        authorName: user.displayName,
        createdAt: DateTime.now(),
        replyCount: 0,
      );
      await _topicRepository.createTopic(topic: topic);
      emit(state.copyWith(isCreating: false));
    } catch (e) {
      emit(state.copyWith(isCreating: false, errorMessage: e.toString()));
    }
  }

  @override
  Future<void> close() {
    _topicsSubscription?.cancel();
    return super.close();
  }
}
```

---

## Step 7 — Replies BloC

**`features/replies/bloc/replies_event.dart`**
```dart
import 'package:equatable/equatable.dart';
import 'package:firebase_service/firebase_service.dart';

abstract class RepliesEvent extends Equatable {
  const RepliesEvent();
  @override List<Object?> get props => [];
}

class RepliesSubscribed extends RepliesEvent {
  final String topicId;
  const RepliesSubscribed(this.topicId);
  @override List<Object?> get props => [topicId];
}

class ReplyAddRequested extends RepliesEvent {
  final String topicId;
  final String body;
  const ReplyAddRequested({required this.topicId, required this.body});
  @override List<Object?> get props => [topicId, body];
}

class RepliesUpdated extends RepliesEvent {
  final List<Reply> replies;
  const RepliesUpdated(this.replies);
  @override List<Object?> get props => [replies];
}
```

**`features/replies/bloc/replies_state.dart`**
```dart
import 'package:equatable/equatable.dart';
import 'package:firebase_service/firebase_service.dart';

enum RepliesStatus { initial, loading, success, failure }

class RepliesState extends Equatable {
  final RepliesStatus status;
  final List<Reply> replies;
  final bool isPosting;
  final String? errorMessage;

  const RepliesState({
    this.status = RepliesStatus.initial,
    this.replies = const [],
    this.isPosting = false,
    this.errorMessage,
  });

  RepliesState copyWith({
    RepliesStatus? status,
    List<Reply>? replies,
    bool? isPosting,
    String? errorMessage,
  }) => RepliesState(
    status: status ?? this.status,
    replies: replies ?? this.replies,
    isPosting: isPosting ?? this.isPosting,
    errorMessage: errorMessage,
  );

  @override List<Object?> get props => [status, replies, isPosting, errorMessage];
}
```

**`features/replies/bloc/replies_bloc.dart`**
```dart
import 'dart:async';
import 'package:firebase_service/firebase_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'replies_event.dart';
import 'replies_state.dart';

class RepliesBloc extends Bloc<RepliesEvent, RepliesState> {
  RepliesBloc({
    required ReplyRepository replyRepository,
    required TopicRepository topicRepository,
    required AuthService authService,
  })  : _replyRepository = replyRepository,
        _topicRepository = topicRepository,
        _authService = authService,
        super(const RepliesState()) {
    on<RepliesSubscribed>(_onSubscribed);
    on<ReplyAddRequested>(_onAdd);
    on<RepliesUpdated>(_onUpdated);
  }

  final ReplyRepository _replyRepository;
  final TopicRepository _topicRepository;
  final AuthService _authService;
  StreamSubscription? _repliesSubscription;

  void _onSubscribed(RepliesSubscribed event, Emitter<RepliesState> emit) {
    emit(state.copyWith(status: RepliesStatus.loading));
    _repliesSubscription?.cancel();
    _repliesSubscription = _replyRepository.getReplies(event.topicId).listen(
      (replies) => add(RepliesUpdated(replies)),
      onError: (e) => emit(state.copyWith(
        status: RepliesStatus.failure,
        errorMessage: e.toString(),
      )),
    );
  }

  void _onUpdated(RepliesUpdated event, Emitter<RepliesState> emit) {
    emit(state.copyWith(status: RepliesStatus.success, replies: event.replies));
  }

  Future<void> _onAdd(ReplyAddRequested event, Emitter<RepliesState> emit) async {
    emit(state.copyWith(isPosting: true, errorMessage: null));
    try {
      final user = _authService.currentUser!;
      final reply = Reply(
        id: '',
        body: event.body.trim(),
        authorId: user.uid,
        authorName: user.displayName,
        createdAt: DateTime.now(),
      );
      await _replyRepository.addReply(topicId: event.topicId, reply: reply);
      await _topicRepository.incrementReplyCount(event.topicId);
      emit(state.copyWith(isPosting: false));
    } catch (e) {
      emit(state.copyWith(isPosting: false, errorMessage: e.toString()));
    }
  }

  @override
  Future<void> close() {
    _repliesSubscription?.cancel();
    return super.close();
  }
}
```

---

## Step 8 — Router

**`shared/router/app_router.dart`**
```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/auth/bloc/auth_state.dart';
import '../../features/auth/views/login_page.dart';
import '../../features/auth/views/signup_page.dart';
import '../../features/topics/views/topics_page.dart';
import '../../features/topics/views/create_topic_page.dart';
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
          builder: (_, state) {
            final topicId = state.pathParameters['topicId']!;
            final topic = state.extra as dynamic; // pass Topic object
            return TopicDetailPage(topicId: topicId, topic: topic);
          },
        ),
      ],
    ),
  ],
);
```

---

## Step 9 — UI Views

### 9.1 Login Page

**`features/auth/views/login_page.dart`**
```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      context.read<AuthBloc>().add(AuthLoginRequested(
        email: _emailController.text,
        password: _passwordController.text,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
        },
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.forum_rounded, size: 64, color: Colors.deepOrange),
                    const SizedBox(height: 16),
                    Text(
                      'FAST Forums',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Email is required';
                        if (!RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v.trim())) {
                          return 'Enter a valid email';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Password is required';
                        if (v.length < 6) return 'Password must be at least 6 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (context, state) {
                        return FilledButton(
                          onPressed: state.isLoading ? null : _submit,
                          child: state.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('Sign In'),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => context.go('/signup'),
                      child: const Text("Don't have an account? Sign Up"),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

### 9.2 Signup Page

**`features/auth/views/signup_page.dart`**
- Same structure as LoginPage but includes a `displayName` TextFormField
- Validator: name must not be empty
- On submit: dispatch `AuthSignUpRequested` with displayName, email, password

### 9.3 Topics Page

**`features/topics/views/topics_page.dart`**
```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_service/firebase_service.dart';
import '../bloc/topics_bloc.dart';
import '../bloc/topics_event.dart';
import '../bloc/topics_state.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../widgets/topic_card.dart';

class TopicsPage extends StatelessWidget {
  const TopicsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => TopicsBloc(
        topicRepository: context.read<TopicRepository>(),
        authService: context.read<AuthService>(),
      )..add(TopicsSubscribed()),
      child: const _TopicsView(),
    );
  }
}

class _TopicsView extends StatelessWidget {
  const _TopicsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FAST Forums'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
            onPressed: () => context.read<AuthBloc>().add(AuthLogoutRequested()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/topics/create'),
        icon: const Icon(Icons.add),
        label: const Text('New Topic'),
      ),
      body: BlocBuilder<TopicsBloc, TopicsState>(
        builder: (context, state) {
          if (state.status == TopicsStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == TopicsStatus.failure) {
            return Center(child: Text('Error: ${state.errorMessage}'));
          }
          if (state.topics.isEmpty) {
            return const Center(
              child: Text('No topics yet. Start the first one!'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
            itemCount: state.topics.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final topic = state.topics[index];
              return TopicCard(
                topic: topic,
                onTap: () => context.go('/topics/${topic.id}', extra: topic),
              );
            },
          );
        },
      ),
    );
  }
}
```

### 9.4 Topic Card Widget

**`features/topics/widgets/topic_card.dart`**
```dart
import 'package:firebase_service/firebase_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TopicCard extends StatelessWidget {
  const TopicCard({super.key, required this.topic, required this.onTap});

  final Topic topic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(                      // implicit animation
      duration: const Duration(milliseconds: 300),
      child: Card(
        elevation: 2,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  topic.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      child: Text(
                        topic.authorName.isNotEmpty
                            ? topic.authorName[0].toUpperCase()
                            : '?',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'By ${topic.authorName} · ${DateFormat('d MMM yyyy').format(topic.createdAt)}',
                        style: Theme.of(context).textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Chip(
                      label: Text('${topic.replyCount} REPLIES'),
                      labelStyle: const TextStyle(fontSize: 11),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

### 9.5 Create Topic Page

**`features/topics/views/create_topic_page.dart`**
```dart
// Form with two fields: Title and Body
// Validator: title min 5 chars, body min 10 chars
// On submit: dispatch TopicCreateRequested
// Show loader during submission via BlocBuilder (isCreating)
// On success (isCreating goes false and no error): context.pop()
// Show SnackBar on error
```

Full implementation:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/topics_bloc.dart';
import '../bloc/topics_event.dart';
import '../bloc/topics_state.dart';

class CreateTopicPage extends StatefulWidget {
  const CreateTopicPage({super.key});
  @override State<CreateTopicPage> createState() => _CreateTopicPageState();
}

class _CreateTopicPageState extends State<CreateTopicPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      context.read<TopicsBloc>().add(TopicCreateRequested(
        title: _titleController.text,
        body: _bodyController.text,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TopicsBloc, TopicsState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage!), backgroundColor: Colors.red),
          );
        }
        if (!state.isCreating && state.status == TopicsStatus.success && state.errorMessage == null) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('New Topic')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                maxLength: 150,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Title is required';
                  if (v.trim().length < 5) return 'Title must be at least 5 characters';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _bodyController,
                decoration: const InputDecoration(
                  labelText: 'Body',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
                maxLines: 8,
                maxLength: 2000,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Body is required';
                  if (v.trim().length < 10) return 'Body must be at least 10 characters';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              BlocBuilder<TopicsBloc, TopicsState>(
                builder: (context, state) => FilledButton(
                  onPressed: state.isCreating ? null : _submit,
                  child: state.isCreating
                      ? const SizedBox(height: 20, width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Post Topic'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

### 9.6 Topic Detail Page

**`features/replies/views/topic_detail_page.dart`**
```dart
// - Accepts topicId and Topic (extra) via GoRouter
// - Provides RepliesBloc scoped to this page
// - Dispatches RepliesSubscribed(topicId) on init
// - Shows topic title, body, author, timestamp at top
// - Scrollable list of ReplyCard widgets
// - Sticky bottom ReplyInput (TextField + Send button)
// - Loader in list when status == loading
// - Loader on send button when isPosting == true
// - Validate reply: min 1 char, not blank
// - Clear text field after successful post

import 'package:firebase_service/firebase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../bloc/replies_bloc.dart';
import '../bloc/replies_event.dart';
import '../bloc/replies_state.dart';
import '../widgets/reply_card.dart';

class TopicDetailPage extends StatefulWidget {
  const TopicDetailPage({super.key, required this.topicId, required this.topic});
  final String topicId;
  final Topic topic;
  @override State<TopicDetailPage> createState() => _TopicDetailPageState();
}

class _TopicDetailPageState extends State<TopicDetailPage> {
  final _replyController = TextEditingController();

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  void _sendReply(BuildContext context) {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;
    context.read<RepliesBloc>().add(ReplyAddRequested(
      topicId: widget.topicId,
      body: text,
    ));
    _replyController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => RepliesBloc(
        replyRepository: context.read<ReplyRepository>(),
        topicRepository: context.read<TopicRepository>(),
        authService: context.read<AuthService>(),
      )..add(RepliesSubscribed(widget.topicId)),
      child: Builder(builder: (context) {
        return Scaffold(
          appBar: AppBar(title: Text(widget.topic.title, overflow: TextOverflow.ellipsis)),
          body: Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.topic.title,
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(
                              'By ${widget.topic.authorName} · ${DateFormat('d MMM yyyy').format(widget.topic.createdAt)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                            Text(widget.topic.body),
                            const Divider(height: 32),
                            Text('Replies', style: Theme.of(context).textTheme.titleMedium),
                          ],
                        ),
                      ),
                    ),
                    BlocBuilder<RepliesBloc, RepliesState>(
                      builder: (context, state) {
                        if (state.status == RepliesStatus.loading) {
                          return const SliverToBoxAdapter(
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        if (state.replies.isEmpty) {
                          return const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('No replies yet. Be the first!'),
                            ),
                          );
                        }
                        return SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => ReplyCard(reply: state.replies[index]),
                            childCount: state.replies.length,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              BlocBuilder<RepliesBloc, RepliesState>(
                builder: (context, state) => Padding(
                  padding: EdgeInsets.only(
                    left: 16, right: 8, top: 8,
                    bottom: MediaQuery.of(context).viewInsets.bottom + 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _replyController,
                          decoration: const InputDecoration(
                            hintText: 'Write a reply...',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          maxLines: 3,
                          minLines: 1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      state.isPosting
                          ? const CircularProgressIndicator()
                          : IconButton.filled(
                              icon: const Icon(Icons.send),
                              onPressed: () => _sendReply(context),
                            ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
```

### 9.7 Reply Card Widget

**`features/replies/widgets/reply_card.dart`**
```dart
import 'package:firebase_service/firebase_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ReplyCard extends StatelessWidget {
  const ReplyCard({super.key, required this.reply});
  final Reply reply;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            child: Text(
              reply.authorName.isNotEmpty ? reply.authorName[0].toUpperCase() : '?',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AnimatedSize(                     // implicit animation
              duration: const Duration(milliseconds: 200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(reply.authorName,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 8),
                      Text(
                        DateFormat('d MMM yyyy').format(reply.createdAt),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(reply.body),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
```

---

## Step 10 — App Entry & Theme

**`apps/forums_ui/lib/app.dart`**
```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/bloc/auth_state.dart';
import 'shared/router/app_router.dart';

class ForumsApp extends StatelessWidget {
  const ForumsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) => appRouter.refresh(),
      child: MaterialApp.router(
        title: 'FAST Forums',
        routerConfig: appRouter,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
        ),
      ),
    );
  }
}
```

---

## Step 11 — Unit Tests (Mockito)

### 11.1 Generate mocks

In `packages/firebase_service/test/` create a `mocks.dart`:
```dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mockito/annotations.dart';

@GenerateMocks([
  FirebaseAuth,
  User,
  UserCredential,
  FirebaseFirestore,
  CollectionReference,
  DocumentReference,
  QuerySnapshot,
  QueryDocumentSnapshot,
  DocumentSnapshot,
])
void main() {}
```

Run: `dart run build_runner build`

### 11.2 Auth Service Test

**`test/auth/firebase_auth_service_test.dart`**
```dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_service/firebase_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import '../mocks.mocks.dart';

void main() {
  late MockFirebaseAuth mockFirebaseAuth;
  late MockUser mockUser;
  late MockUserCredential mockUserCredential;
  late FirebaseAuthService authService;

  setUp(() {
    mockFirebaseAuth = MockFirebaseAuth();
    mockUser = MockUser();
    mockUserCredential = MockUserCredential();
    authService = FirebaseAuthService(firebaseAuth: mockFirebaseAuth);

    when(mockUser.uid).thenReturn('test-uid');
    when(mockUser.email).thenReturn('test@example.com');
    when(mockUser.displayName).thenReturn('Test User');
    when(mockUserCredential.user).thenReturn(mockUser);
  });

  group('FirebaseAuthService', () {
    test('signIn returns AuthUser on success', () async {
      when(mockFirebaseAuth.signInWithEmailAndPassword(
        email: anyNamed('email'),
        password: anyNamed('password'),
      )).thenAnswer((_) async => mockUserCredential);

      final result = await authService.signIn(
        email: 'test@example.com',
        password: 'password123',
      );

      expect(result.uid, 'test-uid');
      expect(result.email, 'test@example.com');
    });

    test('signIn throws mapped exception on FirebaseAuthException', () async {
      when(mockFirebaseAuth.signInWithEmailAndPassword(
        email: anyNamed('email'),
        password: anyNamed('password'),
      )).thenThrow(FirebaseAuthException(code: 'wrong-password'));

      expect(
        () => authService.signIn(email: 'test@example.com', password: 'wrong'),
        throwsA(isA<Exception>().having(
          (e) => e.toString(), 'message', contains('Incorrect password'),
        )),
      );
    });

    test('signOut calls FirebaseAuth.signOut', () async {
      when(mockFirebaseAuth.signOut()).thenAnswer((_) async {});
      await authService.signOut();
      verify(mockFirebaseAuth.signOut()).called(1);
    });
  });
}
```

### 11.3 Topic Repository Test

**`test/firestore/topic_repository_test.dart`**
```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_service/firebase_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import '../mocks.mocks.dart';

void main() {
  late MockFirebaseFirestore mockFirestore;
  late MockCollectionReference<Map<String, dynamic>> mockCollection;
  late MockDocumentReference<Map<String, dynamic>> mockDocRef;
  late FirestoreTopicRepository repository;

  setUp(() {
    mockFirestore = MockFirebaseFirestore();
    mockCollection = MockCollectionReference();
    mockDocRef = MockDocumentReference();
    repository = FirestoreTopicRepository(firestore: mockFirestore);

    when(mockFirestore.collection('topics')).thenReturn(mockCollection);
  });

  group('FirestoreTopicRepository', () {
    test('createTopic calls collection.add with correct data', () async {
      when(mockCollection.add(any)).thenAnswer((_) async => mockDocRef);

      final topic = Topic(
        id: '',
        title: 'Test Topic',
        body: 'Test body content',
        authorId: 'uid-1',
        authorName: 'Alice',
        createdAt: DateTime(2026, 1, 1),
        replyCount: 0,
      );

      await repository.createTopic(topic: topic);

      verify(mockCollection.add(argThat(containsPair('title', 'Test Topic')))).called(1);
    });

    test('incrementReplyCount calls document update with FieldValue.increment', () async {
      when(mockCollection.doc(any)).thenReturn(mockDocRef);
      when(mockDocRef.update(any)).thenAnswer((_) async {});

      await repository.incrementReplyCount('topic-123');

      verify(mockCollection.doc('topic-123')).called(1);
      verify(mockDocRef.update(any)).called(1);
    });
  });
}
```

### 11.4 Reply Repository Test

**`test/firestore/reply_repository_test.dart`**
```dart
// Similar pattern to topic_repository_test.dart
// Stub mockFirestore.collection('topics').doc(topicId).collection('replies').add(...)
// Test: addReply calls replies sub-collection with correct authorId and body
// Test: getReplies returns a stream (stub snapshots())
```

---

## Step 12 — Implicit Animations

Add these where indicated in the code above, plus:

1. **`AnimatedSwitcher`** — wrap the body of TopicsPage to animate between loading/list states
2. **`AnimatedContainer`** — already on TopicCard for hover/selection effects
3. **`AnimatedSize`** — already on ReplyCard to smoothly expand new replies
4. **`TweenAnimationBuilder`** — on the reply count chip in TopicCard to count up when updated:
```dart
TweenAnimationBuilder<int>(
  tween: IntTween(begin: 0, end: topic.replyCount),
  duration: const Duration(milliseconds: 500),
  builder: (context, value, _) => Text('$value REPLIES'),
)
```

---

## Step 13 — Build & Run Checklist

```bash
# From workspace root
cd packages/firebase_service
dart run build_runner build --delete-conflicting-outputs
flutter test

cd ../../apps/forums_ui
flutter pub get
flutter run
```

Verify:
- [ ] Sign Up creates user in Firebase Auth console
- [ ] Login redirects to Topics page
- [ ] Logout redirects to Login
- [ ] Create topic appears in Firestore and in list immediately (real-time)
- [ ] Open topic → replies load
- [ ] Add reply → reply count increments
- [ ] All loaders show during async operations
- [ ] All validation errors show inline
- [ ] Error SnackBars appear for network/auth failures
- [ ] All unit tests pass

---

## Dependencies Quick Reference

| Package | Version | Purpose |
|---|---|---|
| flutter_bloc | ^8.1.6 | BloC state management |
| equatable | ^2.0.5 | Value equality in states/events |
| go_router | ^14.2.7 | Declarative routing with auth redirect |
| firebase_core | ^3.3.0 | Firebase initialization |
| firebase_auth | ^5.1.4 | Email/password auth |
| cloud_firestore | ^5.2.1 | Realtime database |
| intl | ^0.19.0 | Date formatting |
| mockito | ^5.4.4 | Test stubs |
| build_runner | ^2.4.11 | Code generation for mockito |
| bloc_test | ^9.1.7 | BloC-specific test helpers |

---

## Notes for the Coding Agent

1. **Do not store API keys in code.** Firebase config comes from `google-services.json` / `GoogleService-Info.plist` only.
2. **All Firebase calls go in `packages/firebase_service` only.** The `apps/forums_ui` layer must only talk to abstract interfaces (`AuthService`, `TopicRepository`, `ReplyRepository`).
3. **Every BloC event handler must emit a loading state before async work and a result/error state after.**
4. **`go_router`'s `redirect` relies on `AuthBloc` state.** Call `appRouter.refresh()` inside a `BlocListener` whenever auth status changes.
5. **`RepliesBloc` is scoped to `TopicDetailPage`.** Do not provide it globally; create it in the page's `BlocProvider`.
6. **`TopicsBloc` is scoped to `TopicsPage`** for the same reason.
7. Run `dart run build_runner build` inside `packages/firebase_service` before running tests to generate mock classes.
8. **Firestore rules must be deployed** before going to production; the test-mode rules expire after 30 days.
```
