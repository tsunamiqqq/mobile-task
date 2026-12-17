part of 'split.dart';

class SplitAdapter extends TypeAdapter<Split> {
  @override
  final int typeId = 3;

  @override
  Split read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Split(
      memberId: fields[0] as String,
      amount: fields[1] as double,
      isPaid: fields[2] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, Split obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.memberId)
      ..writeByte(1)
      ..write(obj.amount)
      ..writeByte(2)
      ..write(obj.isPaid);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SplitAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}