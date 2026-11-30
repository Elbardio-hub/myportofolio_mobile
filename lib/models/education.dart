import 'package:json_annotation/json_annotation.dart';

part 'education.g.dart';

/// Riwayat pendidikan, disinkronkan dengan `EducationSerializer` di Django.
///
/// Field yang dihitung atau ditetapkan server (`id`, `is_ongoing`,
/// `is_starred`, `star_count`, `starred_by_names`) hanya dibaca dari JSON
/// dan tidak pernah dikirim balik lewat [toJson].
@JsonSerializable(fieldRename: FieldRename.snake)
class Education {
  const Education({
    required this.school,
    required this.degree,
    required this.startedYear,
    this.endedYear,
    this.description = '',
    this.id,
    this.isOngoing = false,
    this.isStarred = false,
    this.starCount = 0,
    this.starredByNames = '',
  });

  factory Education.fromJson(Map<String, dynamic> json) =>
      _$EducationFromJson(json);

  @JsonKey(includeToJson: false)
  final String? id;
  final String school;
  final String degree;
  final int startedYear;

  /// `null` berarti pendidikan masih berlangsung.
  final int? endedYear;
  @JsonKey(defaultValue: '')
  final String description;

  @JsonKey(includeToJson: false, defaultValue: false)
  final bool isOngoing;
  @JsonKey(includeToJson: false, defaultValue: false)
  final bool isStarred;
  @JsonKey(includeToJson: false, defaultValue: 0)
  final int starCount;
  @JsonKey(includeToJson: false, defaultValue: '')
  final String starredByNames;

  /// Contoh: `2024 - Sekarang` atau `2021 - 2024`.
  String get period => '$startedYear - ${endedYear ?? 'Sekarang'}';

  Map<String, dynamic> toJson() => _$EducationToJson(this);
}
