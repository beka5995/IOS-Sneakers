import '../models/product.dart';

// Local teaching catalog. Prices are illustrative USD values, not live offers.
// IDs are reserved outside the API's catalog range so both sources share a cart.
const sneakerProducts = <Product>[
  Product(
    id: 100001,
    title: 'Nike Air Force 1 White',
    price: 110,
    description: 'White sneakers for everyday outfits. Local store catalog.',
    category: 'Nike',
    imageUrl: 'assets/images/shoe_0.jpg',
    rating: 0,
    reviewCount: 0,
  ),
  Product(
    id: 100002,
    title: 'Nike Air Force 1 Grey',
    price: 115,
    description:
        'Grey sneakers with a versatile everyday style. Local store catalog.',
    category: 'Nike',
    imageUrl: 'assets/images/shoe_1.jpg',
    rating: 0,
    reviewCount: 0,
  ),
  Product(
    id: 100003,
    title: 'Adidas Superstar',
    price: 100,
    description: 'Classic black and white sneakers. Local store catalog.',
    category: 'Adidas',
    imageUrl: 'assets/images/shoe_2.jpg',
    rating: 0,
    reviewCount: 0,
  ),
  Product(
    id: 100004,
    title: 'Adidas Grey',
    price: 95,
    description: 'Grey Adidas sneakers. Local store catalog.',
    category: 'Adidas',
    imageUrl: 'assets/images/shoe_3.jpg',
    rating: 0,
    reviewCount: 0,
  ),
  Product(
    id: 100005,
    title: 'Nike Air Max 270 React',
    price: 150,
    description:
        'Sport-inspired sneakers with a contrasting sole. Local store catalog.',
    category: 'Nike',
    imageUrl: 'assets/images/shoe_4.jpg',
    rating: 0,
    reviewCount: 0,
  ),
  Product(
    id: 100006,
    title: 'Nike Blue',
    price: 105,
    description: 'Blue Nike sneakers. Local store catalog.',
    category: 'Nike',
    imageUrl: 'assets/images/shoe_5.jpg',
    rating: 0,
    reviewCount: 0,
  ),
];
