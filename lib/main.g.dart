// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'main.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class FeedbackDataAdapter extends TypeAdapter<FeedbackData> {
  @override
  final int typeId = 0;

  @override
  FeedbackData read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return FeedbackData(
      rating: fields[0] as int,
      thumbsUp: fields[1] as bool?,
      comments: fields[2] as String,
      timestamp: fields[3] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, FeedbackData obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.rating)
      ..writeByte(1)
      ..write(obj.thumbsUp)
      ..writeByte(2)
      ..write(obj.comments)
      ..writeByte(3)
      ..write(obj.timestamp);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FeedbackDataAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
