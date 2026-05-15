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
