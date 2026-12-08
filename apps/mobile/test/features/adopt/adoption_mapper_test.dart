import 'package:flutter_test/flutter_test.dart';
import 'package:pawlink/features/adopt/data/adoption_mapper.dart';
import 'package:pawlink/features/adopt/data/adoption_models.dart';

Map<String, dynamic> profileJson() => {
  'id': 'a1',
  'name': 'Loulou',
  'species': 'dog',
  'breed': 'Berger des Atlas',
  'sex': 'female',
  'ageMonths': 18,
  'photos': ['http://10.0.2.2:4000/photos/loulou.jpg'],
  'healthStatus': 'Vaccinée, stérilisée',
  'vaccinations': [
    {'name': 'Rage', 'date': '2026-03-01T00:00:00.000Z'},
  ],
  'medicalHistory': [
    {'date': '2026-02-01T00:00:00.000Z', 'note': 'Soignée pour une patte'},
  ],
  'behavior': ['Douce', 'Sociable'],
  'careNeeds': ['Jardin'],
  'story': 'Trouvée près du marché.',
  'shelter': {'id': 'u9', 'name': 'Refuge Dar El Hayawan'},
  'ownerId': 'u9',
  'location': {'lat': 36.75, 'lng': 3.05, 'address': 'Alger'},
  'status': 'approved',
  'createdAt': '2026-04-12T10:00:00.000Z',
};

void main() {
  test('reads a full adoption profile', () {
    final listing = AdoptionMapper.profile(profileJson());

    expect(listing.id, 'a1');
    expect(listing.name, 'Loulou');
    expect(listing.species, Species.dog);
    expect(listing.sex, AnimalSex.female);
    expect(listing.ageMonths, 18);
    expect(listing.coverPhoto, endsWith('loulou.jpg'));
    expect(listing.vaccinations.single.name, 'Rage');
    expect(listing.medicalHistory.single.note, contains('patte'));
    expect(listing.shelter.name, 'Refuge Dar El Hayawan');
    expect(listing.status, AdoptionStatus.approved);
    expect(listing.location.lat, closeTo(36.75, 1e-9));
  });

  test('never keeps more than three photos or crashes on bad enums', () {
    final listing = AdoptionMapper.profile({
      ...profileJson(),
      'species': 'dragon',
      'sex': 'unknown',
      'status': 'archived',
      'photos': ['a', 'b', 'c', 'd'],
      'ownerPhone': null,
    });

    expect(listing.photos, hasLength(maxAdoptionPhotos));
    expect(listing.species, Species.other);
    expect(listing.sex, AnimalSex.male);
    expect(listing.status, AdoptionStatus.approved);
    expect(listing.ownerPhone, isNull);
  });

  test('reads an adoption request', () {
    final request = AdoptionMapper.request({
      'id': 'r1',
      'adoptionId': 'a1',
      'from': {'id': 'u2', 'name': 'Amine', 'avatar': ''},
      'message': 'J\'ai un jardin.',
      'housing': 'house',
      'experience': true,
      'status': 'accepted',
      'createdAt': '2026-10-01T09:00:00.000Z',
    });

    expect(request.adoptionId, 'a1');
    expect(request.from.name, 'Amine');
    expect(request.housing, HousingType.house);
    expect(request.experience, isTrue);
    expect(request.status, RequestStatus.accepted);
  });
}
