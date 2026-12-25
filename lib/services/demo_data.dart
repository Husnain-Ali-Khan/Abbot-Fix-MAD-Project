import '../models/complaint.dart';
import '../models/provider_profile.dart';
import '../models/review.dart';
import '../models/service_category.dart';

/// Sample data used in DEMO MODE (before Firebase is configured)
/// and as seed examples for Firestore. See seed/seed_data.json.
///
/// Coordinates are approximate Abbottabad area locations for demo only.
class DemoData {
  DemoData._();

  static List<ServiceCategory> services() => const [
        ServiceCategory(
          id: 'barber',
          name: 'Barber',
          description: 'Haircut, beard, facial at home',
          iconName: 'content_cut',
        ),
        ServiceCategory(
          id: 'plumber',
          name: 'Plumber',
          description: 'Leakage, fitting, motor repair',
          iconName: 'plumbing',
        ),
        ServiceCategory(
          id: 'electrician',
          name: 'Electrician',
          description: 'Wiring, fans, UPS, faults',
          iconName: 'electrical_services',
        ),
        ServiceCategory(
          id: 'carpenter',
          name: 'Carpenter',
          description: 'Doors, furniture repair',
          iconName: 'carpenter',
        ),
        ServiceCategory(
          id: 'painter',
          name: 'Painter',
          description: 'Room and house painting',
          iconName: 'format_paint',
        ),
        ServiceCategory(
          id: 'ac_technician',
          name: 'AC Technician',
          description: 'AC service, gas, repair',
          iconName: 'ac_unit',
        ),
        ServiceCategory(
          id: 'cleaner',
          name: 'Home Cleaning',
          description: 'Deep cleaning, sofa, kitchen',
          iconName: 'cleaning_services',
        ),
        ServiceCategory(
          id: 'tutor',
          name: 'Tutor',
          description: 'Home tuition, all classes',
          iconName: 'school',
        ),
      ];

  static List<ProviderProfile> providers() {
    final now = DateTime.now();
    ProviderProfile p({
      required String uid,
      required String name,
      required String serviceId,
      required String area,
      required double lat,
      required double lng,
      required String description,
      required int experience,
      required List<PriceItem> prices,
      required double rating,
      required int reviews,
      required int jobs,
      bool available = true,
      bool online = true,
      bool hasInternet = true,
      bool onJob = false,
      String? shopName,
      String? shopAddress,
      ApprovalStatus approval = ApprovalStatus.approved,
    }) {
      return ProviderProfile(
        uid: uid,
        name: name,
        phone: '+923001234567',
        serviceId: serviceId,
        description: description,
        experienceYears: experience,
        priceList: prices,
        cnic: '13503-1234567-1',
        shopName: shopName,
        shopAddress: shopAddress,
        shopLat: shopName == null ? null : lat,
        shopLng: shopName == null ? null : lng,
        openingTime: shopName == null ? null : '9:00 AM',
        closingTime: shopName == null ? null : '9:00 PM',
        area: area,
        approvalStatus: approval,
        availabilityOn: available,
        availableUntil: available ? now.add(const Duration(hours: 3)) : null,
        // In app = fresh heartbeat. Not in app = heartbeat 10 min old
        // (with switch ON + internet that is the Available example).
        lastSeen: online ? now : now.subtract(const Duration(minutes: 10)),
        hasInternet: hasInternet,
        currentLat: lat,
        currentLng: lng,
        isOnJob: onJob,
        ratingAvg: rating,
        totalReviews: reviews,
        totalJobs: jobs,
      );
    }

    return [
      p(
        uid: 'demo-barber-1',
        name: 'Ahmed Khan',
        serviceId: 'barber',
        area: 'Mandian',
        lat: 34.1680,
        lng: 73.2180,
        description:
            'Professional barber, 10 years experience. Home service with '
            'full kit, neat and hygienic work.',
        experience: 10,
        prices: const [
          PriceItem(name: 'Beard', price: 500),
          PriceItem(name: 'Haircut', price: 1000),
          PriceItem(name: 'Beard + Haircut', price: 1500),
          PriceItem(name: 'Facial', price: 2000),
        ],
        rating: 4.8,
        reviews: 120,
        jobs: 135,
        shopName: 'Ahmed Hair Salon',
        shopAddress: 'Main Bazaar, Mandian, Abbottabad',
      ),
      p(
        uid: 'demo-barber-2',
        name: 'Usman Ali',
        serviceId: 'barber',
        area: 'Jinnahabad',
        lat: 34.1460,
        lng: 73.2110,
        description: 'Young barber, latest styles, kids haircut expert.',
        experience: 5,
        prices: const [
          PriceItem(name: 'Beard', price: 400),
          PriceItem(name: 'Haircut', price: 800),
          PriceItem(name: 'Beard + Haircut', price: 1100),
        ],
        rating: 4.6,
        reviews: 64,
        jobs: 80,
        onJob: true, // shows the Busy badge
      ),
      p(
        uid: 'demo-barber-3',
        name: 'Bilal Ahmed',
        serviceId: 'barber',
        area: 'Supply',
        lat: 34.1600,
        lng: 73.2350,
        description: 'Classic cuts and shave. Shop and home both available.',
        experience: 8,
        prices: const [
          PriceItem(name: 'Beard', price: 500),
          PriceItem(name: 'Haircut', price: 900),
        ],
        rating: 4.7,
        reviews: 92,
        jobs: 110,
        online: false, // Available: switch ON + internet, not in app
        shopName: 'Bilal Barber Shop',
        shopAddress: 'Supply Bazaar, Abbottabad',
      ),
      p(
        uid: 'demo-barber-4',
        name: 'Imran Shah',
        serviceId: 'barber',
        area: 'Kakul Road',
        lat: 34.1750,
        lng: 73.2300,
        description: 'Haircut and beard specialist, evening hours.',
        experience: 7,
        prices: const [
          PriceItem(name: 'Beard', price: 400),
          PriceItem(name: 'Haircut', price: 800),
        ],
        rating: 4.5,
        reviews: 41,
        jobs: 55,
        available: false, // Offline: availability switch is OFF
      ),
      p(
        uid: 'demo-plumber-1',
        name: 'Muhammad Asif',
        serviceId: 'plumber',
        area: 'Nawanshehr',
        lat: 34.1180,
        lng: 73.2380,
        description: 'Leakage, bathroom fitting, water motor and tank work. '
            'Same-day service.',
        experience: 12,
        prices: const [
          PriceItem(name: 'Tap repair labour starting', price: 1000),
          PriceItem(name: 'Leakage repair starting', price: 1500),
          PriceItem(name: 'Motor fitting starting', price: 2500),
        ],
        rating: 4.9,
        reviews: 210,
        jobs: 260,
        shopName: 'Asif Sanitary Store',
        shopAddress: 'Nawanshehr Road, Abbottabad',
      ),
      p(
        uid: 'demo-electrician-1',
        name: 'Shahid Mehmood',
        serviceId: 'electrician',
        area: 'Mirpur',
        lat: 34.1320,
        lng: 73.2050,
        description: 'House wiring, fan, UPS and inverter expert.',
        experience: 9,
        prices: const [
          PriceItem(name: 'Fan repair starting', price: 800),
          PriceItem(name: 'Switch board starting', price: 1000),
          PriceItem(name: 'UPS installation starting', price: 3000),
        ],
        rating: 4.7,
        reviews: 88,
        jobs: 120,
      ),
      p(
        uid: 'demo-painter-1',
        name: 'Rashid Khan',
        serviceId: 'painter',
        area: 'Kakul',
        lat: 34.1850,
        lng: 73.2450,
        description: 'Room and full house painting, neat finishing.',
        experience: 15,
        prices: const [
          PriceItem(name: 'One room labour starting', price: 8000),
          PriceItem(name: 'Per day labour', price: 3500),
        ],
        rating: 4.8,
        reviews: 57,
        jobs: 64,
      ),
      // Pending provider so the Admin approval screen has demo data.
      p(
        uid: 'demo-pending-1',
        name: 'Hamza Tariq',
        serviceId: 'carpenter',
        area: 'Mandian',
        lat: 34.1660,
        lng: 73.2200,
        description: 'Door and furniture repair.',
        experience: 6,
        prices: const [PriceItem(name: 'Door repair starting', price: 1500)],
        rating: 0,
        reviews: 0,
        jobs: 0,
        available: false,
        approval: ApprovalStatus.pending,
      ),
    ];
  }

  static List<Review> reviews() => [
        Review(
          id: 'demo-review-1',
          bookingId: 'demo-booking-old-0',
          userId: 'demo-user-9',
          providerId: 'demo-barber-1',
          userName: 'Ali',
          rating: 5,
          comment: 'Very good work, reached on time. Highly recommended.',
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
        Review(
          id: 'demo-review-2',
          bookingId: 'demo-booking-old-2',
          userId: 'demo-user-8',
          providerId: 'demo-barber-1',
          userName: 'Hassan',
          rating: 4.5,
          comment: 'Neat haircut at home, price was fair.',
          createdAt: DateTime.now().subtract(const Duration(days: 6)),
        ),
      ];

  static List<Complaint> complaints() => [
        Complaint(
          id: 'demo-complaint-1',
          userId: 'demo-user-7',
          providerId: 'demo-plumber-1',
          bookingId: 'demo-booking-old-3',
          userName: 'Sara',
          providerName: 'Muhammad Asif',
          reason: 'Reached late',
          description: 'Provider reached 40 minutes late without informing.',
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ];
}
