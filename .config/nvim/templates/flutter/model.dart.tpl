import 'package:json_annotation/json_annotation.dart';

part '{{snake}}.g.dart';

@JsonSerializable(createJsonSchema: true, fieldRename: FieldRename.snake)
class {{Pascal}} {
  final int id;

  {{Pascal}}({required this.id});

  factory {{Pascal}}.fromJson(Map<String, dynamic> json) =>
      _${{Pascal}}FromJson(json);

  Map<String, dynamic> toJson() => _${{Pascal}}ToJson(this);

  static const jsonSchema = _${{Pascal}}JsonSchema;
}
