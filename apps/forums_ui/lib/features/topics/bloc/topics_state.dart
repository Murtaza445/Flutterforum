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
