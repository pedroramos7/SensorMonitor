import 'package:equatable/equatable.dart';

sealed class SerialState extends Equatable {
  const SerialState();
  @override
  List<Object> get props => [];
}

final class SerialInitial extends SerialState {
  const SerialInitial();
}

final class SerialLoading extends SerialState {
  const SerialLoading();
}

final class SerialSuccess extends SerialState {
  const SerialSuccess(this.serial);
  final String serial;
  @override
  List<Object> get props => [serial];
}

final class SerialFailure extends SerialState {
  const SerialFailure(this.message);
  final String message;
  @override
  List<Object> get props => [message];
}
