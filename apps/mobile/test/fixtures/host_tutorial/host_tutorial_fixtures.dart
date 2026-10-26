import 'package:frndu_mobile/features/host_onboarding/data/host_terms_repository.dart';

// The guideline cards of the 11A frames (GUIDES / PLACEHOLDER in _gen/screens_c.py). Test-only data.

const _placeholder =
    'Placeholder, content from Client. A short explanation of this topic for new hosts, written in a warm and simple way.';

const sampleSections = [
  TutorialSection(id: 's1', topic: TutorialTopic.hostGuidelines, title: 'Host guidelines', body: _placeholder),
  TutorialSection(id: 's2', topic: TutorialTopic.payout, title: 'Payout structure', body: _placeholder),
  TutorialSection(id: 's3', topic: TutorialTopic.conduct, title: 'Code of conduct', body: _placeholder),
  TutorialSection(id: 's4', topic: TutorialTopic.callHandling, title: 'Call handling', body: _placeholder),
];

HostTutorial sampleTutorial({bool video = false, bool updated = false}) => HostTutorial(
  sections: sampleSections,
  termsType: 'host_terms',
  termsVersion: '2.1',
  termsUpdated: updated,
  video: video ? TutorialVideoSource(url: Uri.parse('https://cdn.test/tutorial.mp4'), unlockAt: 0.9) : null,
);

/// The JSON of `GET /host/tutorial` matching [sampleTutorial].
Map<String, Object?> sampleTutorialJson({bool video = false, bool updated = false}) => {
  'sections': [
    for (final s in sampleSections) {'id': s.id, 'topic': s.topic.wire, 'title': s.title, 'body': s.body},
  ],
  'terms': {'type': 'host_terms', 'version': '2.1', 'updated': updated},
  'video': video ? {'url': 'https://cdn.test/tutorial.mp4', 'unlock_at': 0.9} : null,
};
