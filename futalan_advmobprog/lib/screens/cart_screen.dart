import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../models/cart.dart';
import '../services/cart_service.dart';
import '../services/user_service.dart';
import '../widgets/custom_text.dart';
import 'cart_product_detail_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final CartService _cartService = CartService();
  late final Future<List<Cart>> _cartsFuture;

  @override
  void initState() {
    super.initState();
    _cartsFuture = _loadUserCart();
  }

  Future<List<Cart>> _loadUserCart() async {
    final user = await UserService().getUser();

    // Enhancement 3: Render the cart using the saved userId from SharedPreferences.
    return _cartService.getCartsByUserId(user.id);
  }

  void _changeQuantity(Cart cart, CartProduct product, int change) {
    _cartService.updateProductQuantity(
      productId: product.id,
      userId: cart.userId,
      quantity: product.quantity + change,
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon),
      iconSize: 18.sp,
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      constraints: BoxConstraints.tight(Size(32.r, 32.r)),
      style: IconButton.styleFrom(
        backgroundColor: const Color(0x1F009688),
        foregroundColor: Colors.teal,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: AnimatedBuilder(
        animation: _cartService.cartUpdates,
        builder: (context, _) {
          return FutureBuilder<List<Cart>>(
            future: _cartsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: CustomText(
                    text: 'Error: ${snapshot.error}',
                    fontSize: 14.sp,
                  ),
                );
              }

              final carts = _cartService.cachedCarts.isNotEmpty
                  ? _cartService.cachedCarts
                  : snapshot.data ?? [];

              if (carts.isEmpty) {
                return Center(
                  child: CustomText(text: 'No cart found.', fontSize: 14.sp),
                );
              }

              final cart = carts.first;

              return ListView(
                padding: EdgeInsets.all(16.r),
                children: [
                  CustomText(
                    text: 'User #${cart.userId} Cart',
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  SizedBox(height: 14.h),
                  if (cart.products.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 32.h),
                      child: Center(
                        child: CustomText(
                          text: 'Your cart is empty.',
                          fontSize: 14.sp,
                        ),
                      ),
                    )
                  else
                    ...cart.products.map((product) {
                      return Card(
                        margin: EdgeInsets.only(bottom: 14.h),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12.r),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    CartProductDetailScreen(product: product),
                              ),
                            );
                          },
                          child: Padding(
                            padding: EdgeInsets.all(12.r),
                            child: Row(
                              children: [
                                Image.network(
                                  product.thumbnail,
                                  width: 58.w,
                                  height: 58.h,
                                  fit: BoxFit.contain,
                                ),
                                SizedBox(width: 12.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      CustomText(
                                        text: product.title,
                                        fontSize: 14.sp,
                                        fontWeight: FontWeight.bold,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      SizedBox(height: 4.h),
                                      CustomText(
                                        text:
                                            '${product.discountPercentage.toStringAsFixed(0)}% off - \$${product.total.toStringAsFixed(2)} total',
                                        fontSize: 12.sp,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                SizedBox(
                                  width: 92.w,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      _quantityButton(
                                        icon: Icons.remove,
                                        onPressed: () =>
                                            _changeQuantity(cart, product, -1),
                                      ),
                                      SizedBox(
                                        width: 28.w,
                                        child: CustomText(
                                          text: product.quantity.toString(),
                                          fontSize: 16.sp,
                                          fontWeight: FontWeight.bold,
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                      _quantityButton(
                                        icon: Icons.add,
                                        onPressed: () =>
                                            _changeQuantity(cart, product, 1),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  SizedBox(height: 16.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CustomText(text: 'Subtotal:', fontSize: 14.sp),
                      CustomText(
                        text: '\$${cart.total.toStringAsFixed(2)}',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CustomText(text: 'Discounted Total:', fontSize: 14.sp),
                      CustomText(
                        text: '\$${cart.discountedTotal.toStringAsFixed(2)}',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  ElevatedButton(
                    onPressed: cart.products.isEmpty
                        ? null
                        : () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Order confirmed successfully'),
                              ),
                            );
                          },
                    child: const Text('Confirm Order'),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
