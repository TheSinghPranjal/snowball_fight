import 'dart:convert';

import 'package:flutter/services.dart';

import '../../features/gameplay/domain/entities/enemy_archetype.dart';
import '../../features/gameplay/domain/entities/level_config.dart';

/// Loads the campaign from bundled JSON, so battles are tuned without code.
class CampaignRepository {
  const CampaignRepository({this.path = 'assets/config/campaign.json'});

  final String path;

  Future<Campaign> load(AssetBundle bundle) async =>
      parse(await bundle.loadString(path));

  static Campaign parse(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    final archetypes = <String, EnemyArchetype>{};
    for (final e in json['enemies'] as List<dynamic>) {
      final a = EnemyArchetype.fromJson(e as Map<String, dynamic>);
      archetypes[a.id] = a;
    }
    return Campaign(
      archetypes: archetypes,
      regions: [
        for (final r in json['regions'] as List<dynamic>)
          RegionConfig.fromJson(r as Map<String, dynamic>),
      ],
    );
  }
}
