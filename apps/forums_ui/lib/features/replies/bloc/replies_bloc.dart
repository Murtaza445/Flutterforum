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
