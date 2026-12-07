import 'package:flutter_riverpod/flutter_riverpod.dart';

enum SectionKind {
  desk,
  skills,
  skill,
  bank,
  force,
  atlas,
  networks,
  ledger,
  achievements,
  doctrine,
  wonders,
  compendium,
  house,
  settings,
  about,
}

class Section {
  const Section(this.kind, [this.skillId]);
  final SectionKind kind;
  final String? skillId;

  @override
  bool operator ==(Object other) =>
      other is Section && other.kind == kind && other.skillId == skillId;
  @override
  int get hashCode => Object.hash(kind, skillId);
}

class SectionController extends Notifier<Section> {
  @override
  Section build() => const Section(SectionKind.desk);
  void go(Section s) => state = s;
}

final sectionProvider = NotifierProvider<SectionController, Section>(
  SectionController.new,
);
