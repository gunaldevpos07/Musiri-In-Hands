import '../models/business.dart';

List<Business> getSampleBusinesses() {
  return [
    const Business(
      id: '1',
      name: 'GreenLeaf Mart',
      category: 'Shops',
      location: 'Musiri Market Road',
      address: 'Market Road, Musiri',
      phone: '+91 98765 43210',
      description:
          'Daily essentials, groceries, and household products for local families.',
      items: ['Rice', 'Groceries', 'Vegetables', 'Household items'],
      imageUrl:
          'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&w=900&q=80',
      rating: 4.8,
    ),
    const Business(
      id: '2',
      name: 'Peak Pulse Gym',
      category: 'Gyms',
      location: 'Near Bus Stand',
      address: 'Bus Stand Road, Musiri',
      phone: '+91 97888 11223',
      description:
          'Strength training, cardio zones, and group fitness coaching for all levels.',
      items: ['Cardio', 'Strength training', 'Yoga', 'Personal coaching'],
      imageUrl:
          'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=900&q=80',
      rating: 4.9,
    ),
    const Business(
      id: '3',
      name: 'Urban Cart Store',
      category: 'Stores',
      location: 'Town Center',
      address: 'Town Center Plaza, Musiri',
      phone: '+91 96000 33445',
      description:
          'A modern retail store with fashion, home goods, and daily lifestyle picks.',
      items: ['Fashion', 'Home decor', 'Accessories', 'Lifestyle goods'],
      imageUrl:
          'https://images.unsplash.com/photo-1524758631624-e2822e304c36?auto=format&fit=crop&w=900&q=80',
      rating: 4.7,
    ),
    const Business(
      id: '4',
      name: 'SteelCraft Works',
      category: 'Workshops',
      location: 'Industrial Road',
      address: 'Industrial Estate, Musiri',
      phone: '+91 94459 22110',
      description:
          'Precision metal fabrication, repairs, and custom fabrication services.',
      items: ['Fabrication', 'Repair', 'Custom work', 'Metal tools'],
      imageUrl:
          'https://images.unsplash.com/photo-1504307651254-35680f356dfd?auto=format&fit=crop&w=900&q=80',
      rating: 4.8,
    ),
    const Business(
      id: '5',
      name: 'Riverside Stay',
      category: 'Hotels',
      location: 'Kannakudi Road',
      address: 'Kannakudi Road, Musiri',
      phone: '+91 99662 87009',
      description:
          'Comfortable rooms, in-house dining, and a peaceful stay for travelers.',
      items: ['Family rooms', 'Reception service', 'Dining', 'Stay packages'],
      imageUrl:
          'https://images.unsplash.com/photo-1566073771259-6a8506099945?auto=format&fit=crop&w=900&q=80',
      rating: 4.9,
    ),
    const Business(
      id: '6',
      name: 'Spice & Sizzle',
      category: 'Restaurants',
      location: 'Main Bazaar',
      address: 'Main Bazaar, Musiri',
      phone: '+91 98650 44567',
      description:
          'Fresh South Indian meals, family dining, and quick takeaway favorites.',
      items: ['Biriyani', 'South Indian meals', 'Snacks', 'Family dining'],
      imageUrl:
          'https://images.unsplash.com/photo-1552566626-52f8b828add9?auto=format&fit=crop&w=900&q=80',
      rating: 4.6,
    ),
    const Business(
      id: '7',
      name: 'Musiri Care Auto',
      category: 'Services',
      location: 'Periyar Nagar',
      address: 'Periyar Nagar, Musiri',
      phone: '+91 94431 77449',
      description:
          'Vehicle servicing, auto care, and mechanical support for all major brands.',
      items: ['Vehicle repair', 'Service check', 'Battery care', 'Wheels'],
      imageUrl:
          'https://images.unsplash.com/photo-1489824904134-891ab64532f1?auto=format&fit=crop&w=900&q=80',
      rating: 4.5,
    ),
  ];
}
