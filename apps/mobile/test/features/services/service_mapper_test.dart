import 'package:flutter_test/flutter_test.dart';
import 'package:pawlink/features/services/data/service_mapper.dart';
import 'package:pawlink/features/services/data/service_models.dart';

void main() {
  test('reads a full service', () {
    final service = ServiceMapper.service({
      'id': 's1',
      'type': 'vet',
      'name': 'Clinique Vétérinaire El Biar',
      'location': {'lat': 36.76, 'lng': 3.03, 'address': 'Alger'},
      'phone': '+213 555 00 00 00',
      'openNow': true,
      'rating': 4.7,
      'reviewCount': 388,
      'photo': '/mock/vet.jpg',
      'tags': ['urgences', 'chirurgie'],
      'description': 'Clinique ouverte 24/7.',
      'hours': '24/7',
      'ownerId': 'u9',
      'verified': true,
      'pro': true,
    });

    expect(service.name, 'Clinique Vétérinaire El Biar');
    expect(service.type, ServiceType.vet);
    expect(service.rating, closeTo(4.7, 1e-9));
    expect(service.reviewCount, 388);
    expect(service.city, 'Alger');
    expect(service.verified, isTrue);
    expect(service.pro, isTrue);
  });

  test('tolerates unknown enums and missing optionals', () {
    final service = ServiceMapper.service({
      'id': 's2',
      'type': 'spaceship',
      'name': '?',
      'location': {'lat': '36.5', 'lng': '3.1'},
      'rating': '4.2',
    });

    expect(service.type, ServiceType.store);
    expect(service.rating, closeTo(4.2, 1e-9));
    expect(service.reviewCount, 0);
    expect(service.verified, isFalse);
    expect(service.photo, isNull);
    expect(service.tags, isEmpty);
  });

  test('reads a review and a booking', () {
    final review = ServiceMapper.review({
      'id': 'r1',
      'serviceId': 's1',
      'author': {'id': 'u1', 'name': 'Amine', 'avatar': ''},
      'rating': 5,
      'text': 'Très bien.',
      'createdAt': '2026-10-01T09:00:00.000Z',
      'reply': 'Merci !',
    });
    final booking = ServiceMapper.booking({
      'id': 'b1',
      'serviceId': 's1',
      'from': {'id': 'u1', 'name': 'Amine', 'avatar': ''},
      'date': '2026-12-20',
      'time': '14:30',
      'animal': 'Rex',
      'reason': 'Vaccin',
      'status': 'confirmed',
      'createdAt': '2026-12-01T09:00:00.000Z',
    });

    expect(review.rating, 5);
    expect(review.reply, 'Merci !');
    expect(booking.status, BookingStatus.confirmed);
    expect(booking.date, '2026-12-20');
    expect(booking.isActive, isTrue);
  });
}
