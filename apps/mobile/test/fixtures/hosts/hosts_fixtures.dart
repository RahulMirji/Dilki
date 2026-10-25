import 'package:frndu_mobile/features/hosts/data/hosts_models.dart';

// The sample hosts of the design generator (HOSTS in _gen/lib2.py). Test-only data.

final sampleNow = DateTime.utc(2026, 10, 21, 12);

const _bio =
    'Hi, I am Priya. I love long talks about books, music and food. I am a good listener, so tell me about your day. '
    'I speak Hindi and English and I am usually online in the evening.';

HostFilters sampleFilters({bool ageGroups = false}) => HostFilters(
  recentSearches: const ['Priya', 'H-10932', 'Ananya'],
  languages: const [
    FilterOption(code: 'hi', label: 'Hindi'),
    FilterOption(code: 'en', label: 'English'),
    FilterOption(code: 'kn', label: 'Kannada'),
    FilterOption(code: 'ta', label: 'Tamil'),
    FilterOption(code: 'te', label: 'Telugu'),
    FilterOption(code: 'mr', label: 'Marathi'),
    FilterOption(code: 'bn', label: 'Bengali'),
  ],
  ageGroups: ageGroups
      ? const [
          FilterOption(code: '18-24', label: '18–24'),
          FilterOption(code: '25-34', label: '25–34'),
          FilterOption(code: '35-44', label: '35–44'),
          FilterOption(code: '45+', label: '45+'),
        ]
      : null,
);

List<HostSummary> sampleResults() => const [
  HostSummary(id: 'h1', name: 'Priya', publicId: 'H-20481', photoUrl: 'priya.jpg', status: HostStatus.online),
  HostSummary(id: 'h2', name: 'Ananya', publicId: 'H-10932', photoUrl: 'ananya.jpg', status: HostStatus.online),
  HostSummary(id: 'h3', name: 'Meera', publicId: 'H-33017', photoUrl: 'priya_full.jpg', status: HostStatus.busy),
  HostSummary(id: 'h4', name: 'Sana', publicId: 'H-41120', photoUrl: 'ananya_alt.jpg', status: HostStatus.online),
];

HostProfile sampleProfile({
  bool longBio = false,
  bool reviews = true,
  bool photos = true,
  bool favorite = false,
  bool video = true,
  bool chat = true,
  HostStatus status = HostStatus.online,
  int balance = 1250,
}) => HostProfile(
  id: 'h1',
  name: 'Priya',
  publicId: 'H-20481',
  status: status,
  age: 24,
  countryCode: 'IN',
  countryName: 'India',
  languages: const ['Hindi', 'English'],
  photos: photos ? const ['priya.jpg', 'priya_full.jpg', 'priya_alt.jpg'] : const [],
  introUrl: 'intro.mp4',
  bio: longBio ? _bio : _bio.substring(0, 150),
  rating: 4.8,
  reviewCount: reviews ? 120 : 0,
  talkHours: 320,
  voiceRate: 40,
  videoRate: video ? 80 : null,
  chatEnabled: chat,
  favorite: favorite,
  ratingCounts: reviews ? const [106, 26, 7, 2, 2] : const [0, 0, 0, 0, 0],
  reviews: reviews
      ? [
          HostReview(
            author: 'Rohan',
            rating: 5,
            text: 'So easy to talk to. Made my evening better.',
            createdAt: sampleNow.subtract(const Duration(days: 2)),
          ),
          HostReview(
            author: 'Vikram',
            rating: 4,
            text: 'Friendly and polite. Good Hindi and English. Would call again for sure.',
            createdAt: sampleNow.subtract(const Duration(days: 7)),
          ),
        ]
      : const [],
  reviewsCursor: reviews ? 'page2' : null,
  balance: balance,
);
