import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'core/theme/app_theme.dart';
import 'core/network/api_client.dart';
import 'features/checkout/services/checkout_service.dart';
import 'features/catalog/models/catalog_models.dart';
import 'features/catalog/services/catalog_service.dart';
import 'features/auth/services/auth_service.dart';
import 'features/orders/services/order_service.dart';
import 'features/addresses/services/address_service.dart';
import 'features/loyalty/services/loyalty_service.dart';
import 'features/settings/services/preferences_service.dart';
import 'features/makers/services/maker_service.dart';
import 'features/admin/services/admin_service.dart';
import 'features/favorites/services/favorites_service.dart';

void main() => runApp(const ChocoDelightApp());

String authErrorMessage(Object error) {
  if (error is ApiException) {
    return switch (error.statusCode) {
      401 => 'تعذر تسجيل الدخول. تأكد من البريد الإلكتروني وكلمة المرور أو وجود الحساب.',
      400 => 'بيانات الدخول غير صالحة. راجع البريد الإلكتروني وكلمة المرور.',
      _ => 'تعذر إتمام تسجيل الدخول حاليًا. حاول مرة أخرى.',
    };
  }
  return 'تعذر الاتصال بالخدمة حاليًا. حاول مرة أخرى.';
}

String couponErrorMessage(Object error) {
  if (error is ApiException && error.statusCode == 400) {
    return 'الكوبون غير متاح أو منتهي الصلاحية.';
  }
  return 'تعذر تطبيق الكوبون حاليًا. حاول مرة أخرى.';
}

String tr(BuildContext context, String english, String arabic) =>
    Directionality.of(context) == TextDirection.rtl ? arabic : english;

String localCategoryName(BuildContext context, String name) {
  return switch (name.trim().toLowerCase()) {
    'gifts' => tr(context, name, 'هدايا'),
    'dark bars' => tr(context, name, 'ألواح داكنة'),
    'truffles' => tr(context, name, 'ترافل'),
    'praline boxes' => tr(context, name, 'علب برالين'),
    _ => name,
  };
}

enum AppScreen {
  home,
  categories,
  categoryProducts,
  search,
  product,
  cart,
  checkout,
  address,
  payment,
  signIn,
  createAccount,
  forgotPassword,
  account,
  orders,
  orderDetails,
  orderSuccess,
  loyalty,
  settings,
  makers,
  makerDetails,
  admin,
  privacy,
  security,
  location,
  favorites,
  paymentMethods,
  help,
  editProfile,
  notificationSettings,
}

class CartItem {
  const CartItem({required this.product, required this.quantity});

  final ProductModel product;
  final int quantity;
}

class ChocoDelightApp extends StatefulWidget {
  const ChocoDelightApp({super.key});

  @override
  State<ChocoDelightApp> createState() => _ChocoDelightAppState();
}

class _ChocoDelightAppState extends State<ChocoDelightApp> {
  bool dark = false;
  bool rtl = false;
  bool notifications = true;
  AppScreen screen = AppScreen.home;
  List<CartItem> cartItems = const [];
  String searchQuery = '';
  bool splash = true;
  bool onboardingCompleted = false;
  bool onboardingChecked = true;
  static const _onboardingKey = 'onboarding_completed_v1';
  final onboardingStorage = const FlutterSecureStorage();
  late final Future<CatalogData> catalogFuture;
  late final Future<CheckoutConfig?> checkoutConfigFuture;
  String? catalogLoadError;
  final checkoutService = CheckoutService();
  final favoritesService = FavoritesService();
  final authService = AuthService();
  final orderService = OrderService();
  ProductModel? selectedProduct;
  String? selectedCategoryId;
  String? selectedMakerSlug;
  CouponResult? coupon;
  String? couponError;
  String address = '';
  bool addressOpenedFromAccount = false;
  AuthUser? authUser;
  String? authToken;
  String? authError;
  String? orderError;
  bool orderLoading = false;
  OrderResult? lastOrder;
  OrderDetails? selectedOrder;
  List<ProductModel> favoriteProducts = const [];
  bool favoritesLoading = false;

  @override
  void initState() {
    super.initState();
    catalogFuture = CatalogService().fetchCatalog().catchError((error) {
      catalogLoadError = error.toString();
      return const CatalogData(categories: [], products: []);
    });
    checkoutConfigFuture = checkoutService.fetchConfig().then<CheckoutConfig?>(
      (value) => value,
      onError: (_, _) => null,
    );
    restoreOnboarding();
    restoreSession();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Timer(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => splash = false);
      });
    });
  }

  Future<void> restoreOnboarding() async {
    try {
      final value = await onboardingStorage.read(key: _onboardingKey);
      if (!mounted) {
        return;
      }
      setState(() {
        onboardingCompleted = value == 'true';
        onboardingChecked = true;
      });
    } catch (_) {
      // Secure storage is unavailable in widget-test hosts and desktop previews.
      if (mounted) {
        setState(() {
          onboardingCompleted = true;
          onboardingChecked = true;
        });
      }
    }
  }

  Future<void> finishOnboarding({required bool signIn}) async {
    try {
      await onboardingStorage.write(key: _onboardingKey, value: 'true');
    } catch (_) {}
    if (!mounted) {
      return;
    }
    setState(() {
      onboardingCompleted = true;
      if (signIn) screen = AppScreen.signIn;
    });
  }

  void open(AppScreen next) => setState(() {
    if (next == AppScreen.address && screen == AppScreen.checkout) {
      addressOpenedFromAccount = false;
    }
    screen = next;
    if (next == AppScreen.favorites && authToken != null) {
      loadFavorites();
    }
  });

  Future<void> loadFavorites() async {
    if (authToken == null) return;
    setState(() => favoritesLoading = true);
    try {
      final products = await favoritesService.list(authToken!);
      if (mounted) setState(() => favoriteProducts = products);
    } catch (_) {
      if (mounted) setState(() => favoriteProducts = const []);
    } finally {
      if (mounted) setState(() => favoritesLoading = false);
    }
  }

  Future<void> toggleFavorite(ProductModel product) async {
    if (authToken == null) {
      open(AppScreen.signIn);
      return;
    }
    final exists = favoriteProducts.any((item) => item.id == product.id);
    setState(() {
      favoriteProducts = exists
          ? favoriteProducts.where((item) => item.id != product.id).toList()
          : [...favoriteProducts, product];
    });
    try {
      if (exists) {
        await favoritesService.remove(authToken!, product.id);
      } else {
        await favoritesService.add(authToken!, product.id);
      }
    } catch (_) {
      if (mounted) loadFavorites();
    }
  }

  void handleSystemBack() {
    final previous = switch (screen) {
      AppScreen.categories => AppScreen.home,
      AppScreen.categoryProducts => AppScreen.categories,
      AppScreen.search => AppScreen.home,
      AppScreen.product => AppScreen.categoryProducts,
      AppScreen.cart => AppScreen.home,
      AppScreen.checkout => AppScreen.cart,
      AppScreen.address =>
        addressOpenedFromAccount ? AppScreen.account : AppScreen.checkout,
      AppScreen.payment => AppScreen.checkout,
      AppScreen.signIn || AppScreen.createAccount => AppScreen.home,
      AppScreen.forgotPassword => AppScreen.signIn,
      AppScreen.account => AppScreen.home,
      AppScreen.orders => AppScreen.account,
      AppScreen.orderDetails => AppScreen.orders,
      AppScreen.orderSuccess => AppScreen.home,
      AppScreen.loyalty => AppScreen.account,
      AppScreen.settings => AppScreen.account,
      AppScreen.makers => AppScreen.home,
      AppScreen.makerDetails => AppScreen.makers,
      AppScreen.admin => AppScreen.account,
      AppScreen.privacy ||
      AppScreen.security ||
      AppScreen.location => AppScreen.settings,
      AppScreen.favorites ||
      AppScreen.paymentMethods ||
      AppScreen.help ||
      AppScreen.editProfile ||
      AppScreen.notificationSettings => AppScreen.account,
      AppScreen.home => null,
    };
    if (previous != null) setState(() => screen = previous);
  }

  void openProduct(ProductModel? product) => setState(() {
    selectedProduct = product;
    screen = AppScreen.product;
  });

  void openCategory(CategoryModel? category) => setState(() {
    selectedCategoryId = category?.id;
    screen = AppScreen.categoryProducts;
  });

  void openMaker(String slug) => setState(() {
    selectedMakerSlug = slug;
    screen = AppScreen.makerDetails;
  });

  int get cartCount =>
      cartItems.fold(0, (total, item) => total + item.quantity);

  void addToCart(ProductModel? product) {
    if (product == null) return;
    setState(() {
      final index = cartItems.indexWhere(
        (item) => item.product.id == product.id,
      );
      if (index == -1) {
        cartItems = [...cartItems, CartItem(product: product, quantity: 1)];
      } else {
        final item = cartItems[index];
        cartItems = [
          for (var i = 0; i < cartItems.length; i++)
            if (i == index)
              CartItem(product: item.product, quantity: item.quantity + 1)
            else
              cartItems[i],
        ];
      }
    });
  }

  void changeCartQuantity(String productId, int delta) {
    setState(() {
      cartItems = cartItems
          .map(
            (item) => item.product.id == productId
                ? CartItem(
                    product: item.product,
                    quantity: item.quantity + delta,
                  )
                : item,
          )
          .where((item) => item.quantity > 0)
          .toList();
    });
  }

  Future<void> applyCoupon(String code, int subtotal) async {
    if (code.trim().isEmpty) return;
    setState(() => couponError = null);
    try {
      final result = await checkoutService.applyCoupon(code.trim(), subtotal);
      if (mounted) setState(() => coupon = result);
    } catch (error) {
      if (mounted) {
        setState(() {
          coupon = null;
          couponError = couponErrorMessage(error);
        });
      }
    }
  }

  void saveAddress(String value) => setState(() => address = value.trim());

  Future<void> signIn(String email, String password) async {
    setState(() => authError = null);
    try {
      final result = await authService.login(email.trim(), password);
      if (mounted) {
        setState(() {
          authUser = result.user;
          authToken = result.token;
          favoriteProducts = const [];
          screen = AppScreen.account;
        });
        loadFavorites();
      }
    } catch (error) {
      if (mounted) setState(() => authError = authErrorMessage(error));
    }
  }

  Future<void> createAccount(String name, String email, String password) async {
    setState(() => authError = null);
    try {
      final result = await authService.register(
        name.trim(),
        email.trim(),
        password,
      );
      if (mounted) {
        setState(() {
          authUser = result.user;
          authToken = result.token;
          favoriteProducts = const [];
          screen = AppScreen.account;
        });
        loadFavorites();
      }
    } catch (error) {
      if (mounted) setState(() => authError = authErrorMessage(error));
    }
  }

  Future<void> restoreSession() async {
    final result = await authService.restoreSession();
    if (!mounted || result == null) return;
    setState(() {
      authUser = result.user;
      authToken = result.token;
    });
    loadFavorites();
  }

  Future<void> signOut() async {
    await authService.clearSession();
    if (!mounted) return;
    setState(() {
      authUser = null;
      authToken = null;
      favoriteProducts = const [];
      address = '';
      screen = AppScreen.home;
    });
  }

  Future<void> placeOrder() async {
    if (address.trim().length < 5 || cartItems.isEmpty) {
      setState(
        () => orderError = 'Add an address and at least one product first.',
      );
      return;
    }
    setState(() {
      orderLoading = true;
      orderError = null;
    });
    try {
      final result = await orderService.placeOrder(
        address: address,
        token: authToken,
        couponCode: coupon?.code,
        items: cartItems
            .map(
              (item) => CartItemPayload(
                productId: item.product.id,
                quantity: item.quantity,
              ),
            )
            .toList(),
      );
      if (mounted) {
        final placedItems = cartItems
            .map(
              (item) => OrderLine(
                title: item.product.title,
                quantity: item.quantity,
                unitPrice: item.product.price,
              ),
            )
            .toList();
        setState(() {
          lastOrder = result;
          selectedOrder = OrderDetails(
            orderNo: result.orderNo,
            status: 'CONFIRMED',
            address: address,
            total: result.total,
            items: placedItems,
          );
          screen = AppScreen.orderSuccess;
        });
      }
    } catch (error) {
      if (mounted) setState(() => orderError = error.toString());
    } finally {
      if (mounted) setState(() => orderLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Choco Delight',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: splash || !onboardingChecked
            ? const SplashScreen()
            : !onboardingCompleted
            ? OnboardingScreen(
                onStart: () => finishOnboarding(signIn: true),
                onGuest: () => finishOnboarding(signIn: false),
              )
            : FutureBuilder<CatalogData>(
                future: catalogFuture,
                builder: (context, snapshot) => PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, result) {
                    if (!didPop) handleSystemBack();
                  },
                  child: AppFrame(
                    catalog: snapshot.data,
                    catalogError: snapshot.hasError || catalogLoadError != null
                        ? 'Catalog is temporarily unavailable.'
                        : null,
                    screen: screen,
                    cartCount: cartCount,
                    dark: dark,
                    rtl: rtl,
                    notifications: notifications,
                    selectedProduct: selectedProduct,
                    selectedCategoryId: selectedCategoryId,
                    selectedMakerSlug: selectedMakerSlug,
                    cartItems: cartItems,
                    checkoutConfigFuture: checkoutConfigFuture,
                    coupon: coupon,
                    couponError: couponError,
                    address: address,
                    addressOpenedFromAccount: addressOpenedFromAccount,
                    onOpenCategory: openCategory,
                    onOpenMaker: openMaker,
                    onNavigate: open,
                    onOpenProduct: openProduct,
                    onToggleTheme: (value) => setState(() => dark = value),
                    onToggleLanguage: () => setState(() => rtl = !rtl),
                    onNotifications: (value) =>
                        setState(() => notifications = value),
                    onAdd: addToCart,
                    onQuantityChange: changeCartQuantity,
                    onApplyCoupon: applyCoupon,
                    onSaveAddress: saveAddress,
                    onOpenAddresses: () => setState(() {
                      addressOpenedFromAccount = true;
                      screen = AppScreen.address;
                    }),
                    authUser: authUser,
                    authToken: authToken,
                    authError: authError,
                    onSignIn: signIn,
                    onCreateAccount: createAccount,
                    onSignOut: signOut,
                    orderError: orderError,
                    orderLoading: orderLoading,
                    lastOrder: lastOrder,
                    selectedOrder: selectedOrder,
                    favoriteProducts: favoriteProducts,
                    favoritesLoading: favoritesLoading,
                    onToggleFavorite: toggleFavorite,
                    onPlaceOrder: placeOrder,
                    onOpenOrder: (order) => setState(() {
                      selectedOrder = order;
                      screen = AppScreen.orderDetails;
                    }),
                    searchQuery: searchQuery,
                    onSearch: (value) => setState(() => searchQuery = value),
                  ),
                ),
              ),
      ),
    );
  }
}

ThemeData buildTheme(Brightness brightness) {
  return AppTheme.build(brightness);
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: Color(0xFF4B2616),
      body: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _SplashDecorPainter()),
          Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset(
                    'assets/assets/svg/Primary Logo — Dark Mode — SVG Vector.svg',
                    width: 156,
                  ),
                  SizedBox(height: 28),
                  Text(
                    'السوق الذكي لحياة أسهل',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      color: Color(0xFFFFFDF8),
                      fontSize: 15,
                      letterSpacing: 0.2,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({
    super.key,
    required this.onStart,
    required this.onGuest,
  });

  final VoidCallback onStart;
  final VoidCallback onGuest;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF9F5ED),
    body: SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(
              height: 380,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _OnboardingDecorPainter()),
                  ),
                  Positioned(
                    top: 68,
                    left: 104,
                    child: Transform.rotate(
                      angle: -0.06,
                      child: Container(
                        width: 210,
                        height: 335,
                        padding: const EdgeInsets.fromLTRB(14, 22, 14, 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFBF8F2),
                          border: Border.all(
                            color: const Color(0xFF3F2115),
                            width: 6,
                          ),
                          borderRadius: BorderRadius.circular(34),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                SvgPicture.asset(
                                  'assets/assets/svg/Brand Symbol — Light Mode — SVG Vector.svg',
                                  width: 22,
                                  height: 22,
                                ),
                                const SizedBox(width: 5),
                                const Text(
                                  'Choco Delight',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Container(
                              height: 82,
                              decoration: BoxDecoration(
                                color: const Color(0xFF512918),
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 70,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF3EADB),
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Container(
                                    height: 70,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF3EADB),
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 70,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF3EADB),
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Container(
                                    height: 70,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF3EADB),
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    top: 90,
                    right: 20,
                    child: _OnboardingBadge(
                      icon: Icons.storefront_outlined,
                      text: '20+ نوع شوكولاتة',
                    ),
                  ),
                  const Positioned(
                    top: 270,
                    left: 18,
                    child: _OnboardingBadge(
                      icon: Icons.local_shipping_outlined,
                      text: 'توصيل سريع',
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 28, 26, 24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3EADB),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'مرحبًا بك في Choco Delight',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 17),
                  const Text(
                    'شوكولاتة استثنائية من أفضل الصنّاع',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 25,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2D1B14),
                    ),
                  ),
                  const SizedBox(height: 11),
                  const Text(
                    'اكتشف ألواح الشوكولاتة والترافل والبرالين والهدايا الفاخرة في تجربة واحدة مليئة بالذوق والفرح.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      color: Color(0xFF806D61),
                    ),
                  ),
                  const SizedBox(height: 17),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 20,
                        height: 6,
                        decoration: BoxDecoration(
                          color: const Color(0xFF512918),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const _OnboardingDot(),
                      const SizedBox(width: 6),
                      const _OnboardingDot(),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: onStart,
                      icon: const Icon(Icons.arrow_back, size: 19),
                      label: const Text(
                        'ابدأ الآن',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF512918),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onGuest,
                    child: const Text(
                      'تصفح كزائر',
                      style: TextStyle(
                        color: Color(0xFF806D61),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _OnboardingBadge extends StatelessWidget {
  const _OnboardingBadge({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      boxShadow: const [
        BoxShadow(
          color: Color(0x16000000),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Row(
      children: [
        Text(
          text,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
        ),
        const SizedBox(width: 7),
        Icon(icon, size: 17, color: const Color(0xFF512918)),
      ],
    ),
  );
}

class _OnboardingDot extends StatelessWidget {
  const _OnboardingDot();
  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    decoration: const BoxDecoration(
      color: Color(0xFFD7CCC0),
      shape: BoxShape.circle,
    ),
  );
}

class _OnboardingDecorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFE2D8CC);
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(-20, 80), radius: 285),
      -.4,
      2.2,
      false,
      paint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(60, 20), radius: 245),
      -.4,
      2.0,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SplashDecorPainter extends CustomPainter {
  const _SplashDecorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color.fromRGBO(255, 253, 248, 0.13)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    canvas.save();
    canvas.translate(size.width * 0.93, -size.height * 0.015);
    canvas.rotate(25 * math.pi / 180);
    canvas.drawCircle(Offset.zero, 160, paint);
    canvas.restore();

    canvas.drawCircle(Offset(-160, size.height - 0.5 * 320), 160, paint);
  }

  @override
  bool shouldRepaint(covariant _SplashDecorPainter oldDelegate) => false;
}

class AppFrame extends StatelessWidget {
  const AppFrame({
    super.key,
    required this.catalog,
    required this.catalogError,
    required this.screen,
    required this.cartCount,
    required this.dark,
    required this.rtl,
    required this.notifications,
    required this.selectedProduct,
    required this.selectedCategoryId,
    required this.selectedMakerSlug,
    required this.cartItems,
    required this.checkoutConfigFuture,
    required this.coupon,
    required this.couponError,
    required this.address,
    required this.addressOpenedFromAccount,
    required this.onNavigate,
    required this.onOpenProduct,
    required this.onOpenCategory,
    required this.onOpenMaker,
    required this.onToggleTheme,
    required this.onToggleLanguage,
    required this.onNotifications,
    required this.onAdd,
    required this.onQuantityChange,
    required this.onApplyCoupon,
    required this.onSaveAddress,
    required this.onOpenAddresses,
    required this.authUser,
    required this.authToken,
    required this.authError,
    required this.onSignIn,
    required this.onCreateAccount,
    required this.onSignOut,
    required this.orderError,
    required this.orderLoading,
    required this.lastOrder,
    required this.selectedOrder,
    required this.favoriteProducts,
    required this.favoritesLoading,
    required this.onToggleFavorite,
    required this.onPlaceOrder,
    required this.onOpenOrder,
    required this.searchQuery,
    required this.onSearch,
  });
  final CatalogData? catalog;
  final String? catalogError;
  final AppScreen screen;
  final int cartCount;
  final bool dark;
  final bool rtl;
  final bool notifications;
  final ProductModel? selectedProduct;
  final String? selectedCategoryId;
  final String? selectedMakerSlug;
  final List<CartItem> cartItems;
  final Future<CheckoutConfig?> checkoutConfigFuture;
  final CouponResult? coupon;
  final String? couponError;
  final String address;
  final bool addressOpenedFromAccount;
  final ValueChanged<AppScreen> onNavigate;
  final ValueChanged<ProductModel?> onOpenProduct;
  final ValueChanged<CategoryModel?> onOpenCategory;
  final ValueChanged<String> onOpenMaker;
  final ValueChanged<bool> onToggleTheme;
  final VoidCallback onToggleLanguage;
  final ValueChanged<bool> onNotifications;
  final ValueChanged<ProductModel?> onAdd;
  final void Function(String productId, int delta) onQuantityChange;
  final Future<void> Function(String code, int subtotal) onApplyCoupon;
  final ValueChanged<String> onSaveAddress;
  final VoidCallback onOpenAddresses;
  final AuthUser? authUser;
  final String? authToken;
  final String? authError;
  final Future<void> Function(String email, String password) onSignIn;
  final Future<void> Function(String name, String email, String password)
  onCreateAccount;
  final VoidCallback onSignOut;
  final String? orderError;
  final bool orderLoading;
  final OrderResult? lastOrder;
  final OrderDetails? selectedOrder;
  final List<ProductModel> favoriteProducts;
  final bool favoritesLoading;
  final ValueChanged<ProductModel> onToggleFavorite;
  final Future<void> Function() onPlaceOrder;
  final ValueChanged<OrderDetails> onOpenOrder;
  final String searchQuery;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    Widget page;
    switch (screen) {
      case AppScreen.home:
        page = HomePage(
          catalog: catalog,
          catalogError: catalogError,
          onNavigate: onNavigate,
          onOpenProduct: onOpenProduct,
          onOpenCategory: onOpenCategory,
          onToggleTheme: () => onToggleTheme(!dark),
          onToggleLanguage: onToggleLanguage,
          onAccount: () => onNavigate(
            authUser == null ? AppScreen.signIn : AppScreen.account,
          ),
          onMakers: () => onNavigate(AppScreen.makers),
          onOpenSearch: () => onNavigate(AppScreen.search),
          onSearch: onSearch,
        );
      case AppScreen.categories:
        page = CategoriesPage(
          catalog: catalog,
          onBack: () => onNavigate(AppScreen.home),
          onOpenProduct: onOpenProduct,
          onOpenCategory: onOpenCategory,
          onSearch: () => onNavigate(AppScreen.search),
          onHelp: () => onNavigate(AppScreen.help),
        );
      case AppScreen.product:
        page = ProductPage(
          product: selectedProduct,
          onBack: () => onNavigate(AppScreen.home),
          isFavorite:
              selectedProduct != null &&
              favoriteProducts.any((item) => item.id == selectedProduct!.id),
          onFavorite: selectedProduct == null
              ? null
              : () => onToggleFavorite(selectedProduct!),
          onAdd: () {
            onAdd(selectedProduct);
            onNavigate(AppScreen.cart);
          },
        );
      case AppScreen.categoryProducts:
        page = CategoryProductsPage(
          catalog: catalog,
          categoryId: selectedCategoryId,
          onBack: () => onNavigate(AppScreen.categories),
          onOpenProduct: onOpenProduct,
          onCart: () => onNavigate(AppScreen.cart),
        );
      case AppScreen.search:
        page = SearchPage(
          catalog: catalog,
          query: searchQuery,
          onBack: () => onNavigate(AppScreen.home),
          onSearch: onSearch,
          onOpenProduct: onOpenProduct,
        );
      case AppScreen.cart:
        page = CartPage(
          count: cartCount,
          items: cartItems,
          coupon: coupon,
          couponError: couponError,
          onBack: () => onNavigate(AppScreen.home),
          onCheckout: () => onNavigate(AppScreen.checkout),
          onQuantityChange: onQuantityChange,
          onApplyCoupon: onApplyCoupon,
        );
      case AppScreen.checkout:
        page = CheckoutPage(
          onBack: () => onNavigate(AppScreen.cart),
          onAddress: () => onNavigate(AppScreen.address),
          onPayment: () => onNavigate(AppScreen.payment),
          items: cartItems,
          checkoutConfigFuture: checkoutConfigFuture,
          coupon: coupon,
          couponError: couponError,
          address: address,
          onApplyCoupon: onApplyCoupon,
          orderError: orderError,
          orderLoading: orderLoading,
          lastOrder: lastOrder,
          onPlaceOrder: onPlaceOrder,
        );
      case AppScreen.address:
        page = AddressPage(
          initialAddress: address,
          token: authToken,
          onBack: () => onNavigate(
            addressOpenedFromAccount ? AppScreen.account : AppScreen.checkout,
          ),
          onSave: (value) {
            onSaveAddress(value);
            onNavigate(
              addressOpenedFromAccount ? AppScreen.account : AppScreen.checkout,
            );
          },
        );
      case AppScreen.payment:
        page = PaymentPage(onBack: () => onNavigate(AppScreen.checkout));
      case AppScreen.signIn:
        page = AuthPage(
          register: false,
          error: authError,
          onBack: () => onNavigate(AppScreen.home),
          onSubmit: (name, email, password) => onSignIn(email, password),
          onSwitch: () => onNavigate(AppScreen.createAccount),
          onForgot: () => onNavigate(AppScreen.forgotPassword),
        );
      case AppScreen.createAccount:
        page = AuthPage(
          register: true,
          error: authError,
          onBack: () => onNavigate(AppScreen.home),
          onSubmit: onCreateAccount,
          onSwitch: () => onNavigate(AppScreen.signIn),
        );
      case AppScreen.forgotPassword:
        page = AuthPage(
          register: false,
          forgotPassword: true,
          error: null,
          onBack: () => onNavigate(AppScreen.signIn),
          onSubmit: (_, _, _) {},
          onSwitch: () => onNavigate(AppScreen.signIn),
        );
      case AppScreen.account:
        page = AccountPage(
          user: authUser,
          onBack: () => onNavigate(AppScreen.home),
          onSignOut: onSignOut,
          onOrders: authToken == null
              ? () => onNavigate(AppScreen.orders)
              : () => onNavigate(AppScreen.orders),
          onLoyalty: () => onNavigate(AppScreen.loyalty),
          onAddresses: onOpenAddresses,
          onSettings: () => onNavigate(AppScreen.settings),
          onFavorites: () => onNavigate(AppScreen.favorites),
          onPaymentMethods: () => onNavigate(AppScreen.paymentMethods),
          onNotifications: () => onNavigate(AppScreen.notificationSettings),
          onHelp: () => onNavigate(AppScreen.help),
          onEditProfile: () => onNavigate(AppScreen.editProfile),
          onAdmin: isAdministrator(authUser)
              ? () => onNavigate(AppScreen.admin)
              : null,
        );
      case AppScreen.orders:
        page = OrdersPage(
          token: authToken,
          onBack: () => onNavigate(AppScreen.account),
          onDetails: onOpenOrder,
        );
      case AppScreen.orderDetails:
        page = OrderDetailsPage(
          order: selectedOrder,
          rtl: rtl,
          onBack: () => onNavigate(AppScreen.orders),
        );
      case AppScreen.orderSuccess:
        page = OrderSuccessPage(
          order: selectedOrder,
          onTrack: () => onNavigate(AppScreen.orderDetails),
          onHome: () => onNavigate(AppScreen.home),
        );
      case AppScreen.loyalty:
        page = LoyaltyPage(
          token: authToken,
          onBack: () => onNavigate(AppScreen.account),
        );
      case AppScreen.settings:
        page = SettingsPage(
          token: authToken,
          dark: dark,
          rtl: rtl,
          notifications: notifications,
          isAdmin: isAdministrator(authUser),
          onBack: () => onNavigate(AppScreen.account),
          onTheme: onToggleTheme,
          onLanguage: onToggleLanguage,
          onNotifications: onNotifications,
          onPrivacy: () => onNavigate(AppScreen.privacy),
          onSecurity: () => onNavigate(
            authUser == null ? AppScreen.signIn : AppScreen.account,
          ),
          onLocation: () => onNavigate(AppScreen.location),
          onAdmin: () => onNavigate(AppScreen.admin),
        );
      case AppScreen.makers:
        page = MakersPage(
          onBack: () => onNavigate(AppScreen.home),
          onDetails: onOpenMaker,
        );
      case AppScreen.makerDetails:
        page = MakerDetailsPage(
          slug: selectedMakerSlug,
          onBack: () => onNavigate(AppScreen.makers),
          onCategories: () => onNavigate(AppScreen.categories),
          onProduct: onOpenProduct,
        );
      case AppScreen.admin:
        page = AdminPage(
          token: authToken,
          onBack: () => onNavigate(AppScreen.account),
        );
      case AppScreen.privacy:
        page = SettingsInfoPage(
          title: tr(context, 'Privacy', 'الخصوصية'),
          icon: Icons.privacy_tip_outlined,
          onBack: () => onNavigate(AppScreen.settings),
          paragraphs: [
            tr(
              context,
              'Your account and order information stays protected and is used only to provide Choco Delight services.',
              'نحافظ على حماية بيانات حسابك وطلباتك ونستخدمها فقط لتقديم خدمات Choco Delight.',
            ),
            tr(
              context,
              'You can contact support at any time to ask about your stored data.',
              'يمكنك التواصل مع الدعم في أي وقت للاستفسار عن بياناتك المحفوظة.',
            ),
          ],
        );
      case AppScreen.security:
        page = SettingsInfoPage(
          title: tr(context, 'Security and sign-in', 'الأمان وتسجيل الدخول'),
          icon: Icons.lock_outline,
          onBack: () => onNavigate(AppScreen.settings),
          paragraphs: [
            tr(
              context,
              'Manage your sign-in session and account security from your account page.',
              'يمكنك إدارة جلسة تسجيل الدخول وأمان الحساب من صفحة الحساب.',
            ),
          ],
        );
      case AppScreen.location:
        page = SettingsInfoPage(
          title: tr(context, 'Location', 'الموقع'),
          icon: Icons.location_on_outlined,
          onBack: () => onNavigate(AppScreen.settings),
          paragraphs: [
            tr(
              context,
              'Location access is used while you are using the app to help with delivery details.',
              'يُستخدم الوصول إلى الموقع أثناء استخدام التطبيق للمساعدة في تفاصيل التوصيل.',
            ),
          ],
        );
      case AppScreen.favorites:
        page = FavoritesPage(
          products: favoriteProducts,
          loading: favoritesLoading,
          onBack: () => onNavigate(AppScreen.account),
          onOpenProduct: onOpenProduct,
          onToggle: onToggleFavorite,
          onAdd: (product) => onAdd(product),
        );
      case AppScreen.paymentMethods:
        page = SettingsInfoPage(
          title: tr(context, 'Payment methods', 'طرق الدفع'),
          icon: Icons.credit_card_outlined,
          onBack: () => onNavigate(AppScreen.account),
          paragraphs: [
            tr(
              context,
              'Saved cards and wallets will appear here when payment is enabled.',
              'ستظهر البطاقات والمحافظ المحفوظة هنا عند تفعيل الدفع.',
            ),
          ],
        );
      case AppScreen.help:
        page = SettingsInfoPage(
          title: tr(context, 'Help and support', 'المساعدة والدعم'),
          icon: Icons.help_outline,
          onBack: () => onNavigate(AppScreen.account),
          paragraphs: [
            tr(
              context,
              'For help with your account or orders, contact Choco Delight support.',
              'للمساعدة في حسابك أو طلباتك، تواصل مع دعم Choco Delight.',
            ),
          ],
        );
      case AppScreen.editProfile:
        page = SettingsInfoPage(
          title: tr(context, 'Edit profile', 'تعديل الملف الشخصي'),
          icon: Icons.edit_outlined,
          onBack: () => onNavigate(AppScreen.account),
          paragraphs: [
            tr(
              context,
              'Profile editing will be available here.',
              'سيكون تعديل الملف الشخصي متاحًا هنا.',
            ),
          ],
        );
      case AppScreen.notificationSettings:
        page = SettingsPage(
          token: authToken,
          dark: dark,
          rtl: rtl,
          notifications: notifications,
          isAdmin: isAdministrator(authUser),
          onBack: () => onNavigate(AppScreen.account),
          onTheme: onToggleTheme,
          onLanguage: onToggleLanguage,
          onNotifications: onNotifications,
          onPrivacy: () => onNavigate(AppScreen.privacy),
          onSecurity: () => onNavigate(
            authUser == null ? AppScreen.signIn : AppScreen.account,
          ),
          onLocation: () => onNavigate(AppScreen.location),
          onAdmin: () => onNavigate(AppScreen.admin),
        );
    }
    return Scaffold(
      body: SizedBox.expand(
        child: Stack(
          children: [
            SafeArea(child: page),
            if (!{
              AppScreen.cart,
              AppScreen.checkout,
              AppScreen.payment,
              AppScreen.address,
              AppScreen.admin,
              AppScreen.orderSuccess,
              AppScreen.settings,
              AppScreen.signIn,
              AppScreen.createAccount,
              AppScreen.forgotPassword,
            }.contains(screen))
              PositionedDirectional(
                start: 28,
                bottom: 104,
                child: _FloatingCartButton(
                  count: cartCount,
                  onTap: () => onNavigate(AppScreen.cart),
                ),
              ),
            if (!{
              AppScreen.product,
              AppScreen.cart,
              AppScreen.checkout,
              AppScreen.payment,
              AppScreen.address,
              AppScreen.admin,
              AppScreen.signIn,
              AppScreen.createAccount,
              AppScreen.forgotPassword,
            }.contains(screen))
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: BottomNav(
                  screen: screen,
                  authUser: authUser,
                  onNavigate: onNavigate,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.catalog,
    required this.catalogError,
    required this.onNavigate,
    required this.onOpenProduct,
    required this.onOpenCategory,
    required this.onToggleTheme,
    required this.onToggleLanguage,
    required this.onAccount,
    required this.onMakers,
    required this.onOpenSearch,
    required this.onSearch,
  });
  final CatalogData? catalog;
  final String? catalogError;
  final ValueChanged<AppScreen> onNavigate;
  final ValueChanged<ProductModel?> onOpenProduct;
  final ValueChanged<CategoryModel?> onOpenCategory;
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleLanguage;
  final VoidCallback onAccount;
  final VoidCallback onMakers;
  final VoidCallback onOpenSearch;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    final products = catalog?.products ?? const <ProductModel>[];
    final categories = catalog?.categories ?? const <CategoryModel>[];
    final colors = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: Directionality.of(context),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HomeHeader(onAccount: onAccount),
            const SizedBox(height: 18),
            Text(
              tr(context, 'Welcome back,', 'مرحبًا سارة،'),
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 15),
            ),
            const SizedBox(height: 3),
            Text(
              tr(
                context,
                'What are you looking for today?',
                'ماذا تبحثين عنه اليوم؟',
              ),
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            _HomeSearch(onChanged: onSearch, onTap: onOpenSearch),
            const SizedBox(height: 20),
            _HomeHero(onPressed: onOpenSearch),
            const SizedBox(height: 24),
            _HomeSectionTitle(
              title: tr(context, 'Featured makers', 'شركات موصى بها'),
              action: tr(context, 'View all', 'عرض الكل'),
              onAction: onMakers,
            ),
            const SizedBox(height: 10),
            _MakerStrip(products: products),
            const SizedBox(height: 22),
            _HomeSectionTitle(
              title: tr(context, 'Shop by category', 'تسوّق حسب التصنيف'),
              action: tr(context, 'View all', 'عرض الكل'),
              onAction: () => onNavigate(AppScreen.categories),
            ),
            const SizedBox(height: 10),
            _CategoryChips(categories: categories, onTap: onOpenCategory),
            const SizedBox(height: 20),
            const _OfferStrip(),
            const SizedBox(height: 22),
            _HomeSectionTitle(
              title: tr(context, 'Picked for you', 'مختارات لك'),
              action: tr(context, 'View all', 'عرض الكل'),
              onAction: () => onNavigate(AppScreen.categories),
            ),
            const SizedBox(height: 10),
            _FeaturedProductStrip(products: products, onTap: onOpenProduct),
            if (catalogError != null) ...[
              const SizedBox(height: 16),
              InfoCard(title: 'Catalog unavailable', subtitle: catalogError!),
            ],
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.onAccount});
  final VoidCallback onAccount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        IconButton(
          onPressed: onAccount,
          tooltip: tr(context, 'Notifications', 'الإشعارات'),
          icon: const Icon(Icons.notifications_none_rounded),
          style: IconButton.styleFrom(
            backgroundColor: colors.surface,
            foregroundColor: colors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.control),
              side: BorderSide(color: colors.outlineVariant),
            ),
          ),
        ),
        const Spacer(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              tr(context, 'Delivery location', 'موقع التوصيل'),
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(
                  Icons.keyboard_arrow_down,
                  size: 16,
                  color: colors.primary,
                ),
                const SizedBox(width: 3),
                Text(
                  tr(context, 'Riyadh, Al Narjis', 'الرياض، حي النرجس'),
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.location_on_outlined,
                  size: 17,
                  color: colors.primary,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _HomeSearch extends StatelessWidget {
  const _HomeSearch({required this.onChanged, required this.onTap});
  final ValueChanged<String> onChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextField(
      onTap: onTap,
      onChanged: onChanged,
      textDirection: TextDirection.rtl,
      decoration: InputDecoration(
        hintText: tr(
          context,
          'Search chocolate, flavour or maker',
          'ابحث عن شوكولاتة، نكهة أو صانع',
        ),
        hintStyle: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
        prefixIcon: Icon(Icons.search, color: colors.primary),
        filled: true,
        fillColor: colors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final english = Directionality.of(context) == TextDirection.ltr;
    return Container(
      height: 197,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xff4b2616),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          Positioned(
            left: -10,
            top: 0,
            bottom: 0,
            width: 170,
            child: Image.asset(
              'assets/chocolate-product-source.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            right: 18,
            top: 20,
            bottom: 16,
            width: 190,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(context, 'Weekly offer', 'عرض الأسبوع'),
                  style: TextStyle(color: Color(0xffffd7a1), fontSize: 13),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    context,
                    'A finer taste\nBetter gifts',
                    'مذاق أرقى\nلهدايا أجمل',
                  ),
                  textAlign: english ? TextAlign.left : TextAlign.right,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: onPressed,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xfffff3df),
                    foregroundColor: const Color(0xff4b2616),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    tr(context, 'Shop now', 'تسوّق الآن'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeSectionTitle extends StatelessWidget {
  const _HomeSectionTitle({
    required this.title,
    required this.action,
    required this.onAction,
  });
  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Text(
          title,
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            foregroundColor: colors.primary,
            padding: EdgeInsets.zero,
          ),
          child: Row(
            children: [
              Text(
                action,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Icon(Icons.chevron_left, size: 16),
            ],
          ),
        ),
      ],
    );
  }
}

class _MakerStrip extends StatelessWidget {
  const _MakerStrip({required this.products});
  final List<ProductModel> products;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final names = <String>[];
    for (final product in products) {
      final name = product.maker?.name;
      if (name != null && name.isNotEmpty && !names.contains(name)) {
        names.add(name);
      }
    }
    if (names.isEmpty) {
      return SizedBox(
        height: 92,
        child: Center(
          child: Text(
            tr(context, 'No makers available', 'لا يوجد صنّاع متاحون'),
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
          ),
        ),
      );
    }
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        reverse: true,
        itemCount: names.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, index) => Container(
          width: 142,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgPicture.asset(
                dark
                    ? 'assets/assets/svg/Brand Symbol — Dark Mode — SVG Vector.svg'
                    : 'assets/assets/svg/Brand Symbol — Light Mode — SVG Vector.svg',
                width: 28,
                height: 28,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 5),
              Text(
                names[index],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.categories, required this.onTap});
  final List<CategoryModel> categories;
  final ValueChanged<CategoryModel?> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (categories.isEmpty) {
      return SizedBox(
        height: 82,
        child: Center(
          child: Text(
            tr(context, 'No categories available', 'لا توجد تصنيفات متاحة'),
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
          ),
        ),
      );
    }
    final labels = categories
        .take(4)
        .map((item) => localCategoryName(context, item.name))
        .toList();
    const icons = [
      Icons.dark_mode_outlined,
      Icons.circle_outlined,
      Icons.diamond_outlined,
      Icons.card_giftcard_outlined,
    ];
    return SizedBox(
      height: 82,
      child: Row(
        textDirection: Directionality.of(context),
        children: [
          for (var index = 0; index < labels.length; index++)
            Expanded(
              child: InkWell(
                onTap: () => onTap(categories[index]),
                borderRadius: BorderRadius.circular(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        icons[index % icons.length],
                        size: 20,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      labels[index],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OfferStrip extends StatelessWidget {
  const _OfferStrip();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.local_offer_outlined, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tr(
                context,
                'Today only\nUse code CHOCO10 at checkout',
                'عروض اليوم فقط\nاستخدمي كود CHOCO10 عند الدفع',
              ),
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 12,
                height: 1.4,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturedProductStrip extends StatelessWidget {
  const _FeaturedProductStrip({required this.products, required this.onTap});
  final List<ProductModel> products;
  final ValueChanged<ProductModel?> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (products.isEmpty) {
      return SizedBox(
        height: 220,
        child: Center(
          child: Text(
            tr(context, 'No products available', 'لا توجد منتجات متاحة'),
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
          ),
        ),
      );
    }
    final items = products.cast<ProductModel?>().toList();
    return SizedBox(
      height: 220,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        reverse: true,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, index) {
          final product = items[index];
          final title = product!.title;
          final image = assetForImage(
            product.image,
            fallback: index.isEven
                ? 'assets/chocolate-product-source.jpg'
                : 'assets/truffles.png',
          );
          return SizedBox(
            width: 160,
            child: GestureDetector(
              onTap: () => onTap(product),
              child: Container(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: colors.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 132,
                      child: Image.asset(image, fit: BoxFit.cover),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 9, 10, 3),
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        '${product.price} EGP',
                        style: TextStyle(
                          color: colors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({
    super.key,
    required this.catalog,
    required this.onBack,
    required this.onOpenProduct,
    required this.onOpenCategory,
    required this.onSearch,
    required this.onHelp,
  });
  final CatalogData? catalog;
  final VoidCallback onBack;
  final ValueChanged<ProductModel?> onOpenProduct;
  final ValueChanged<CategoryModel?> onOpenCategory;
  final VoidCallback onSearch;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final apiCategories = catalog?.categories ?? const <CategoryModel>[];
    final categories = apiCategories.take(6).toList();
    const collectionColors = [
      Color(0xFFF3EADB),
      Color(0xFFEFE6FF),
      Color(0xFFDDF4E8),
      Color(0xFFFFF0D5),
      Color(0xFFF3E4C9),
      Color(0xFFFFE8EE),
    ];
    const collectionIcons = [
      Icons.inventory_2_outlined,
      Icons.inventory_2_outlined,
      Icons.inventory_2_outlined,
      Icons.shopping_bag_outlined,
      Icons.inventory_2_outlined,
      Icons.auto_awesome,
    ];
    return Directionality(
      textDirection: Directionality.of(context),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(29, 10, 29, 104),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 76,
              child: Row(
                children: [
                  _CategoryActionButton(icon: Icons.search, onTap: onSearch),
                  Expanded(
                    child: Text(
                      'تصنيفات الشوكولاتة',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _CategoryActionButton(
                    icon: Icons.arrow_forward,
                    onTap: onBack,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 3),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3EADB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2D4C2)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${catalog?.products.length ?? 0} منتج متاح',
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF806D61),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),
            const Text(
              'ما التصنيف الذي تبحث عنه؟',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 7),
            const Text(
              'اختر التصنيف لاستكشاف الشوكولاتة',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Color(0xFF806D61)),
            ),
            const SizedBox(height: 15),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categories.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 178,
              ),
              itemBuilder: (context, index) {
                final category = categories[index];
                final name = localCategoryName(context, category.name);
                final count =
                    '${catalog!.products.where((product) => product.category?.id == category.id).length} منتجات';
                return _MerchantCollectionCard(
                  name: name,
                  count: count,
                  color: collectionColors[index % collectionColors.length],
                  icon: collectionIcons[index % collectionIcons.length],
                  onTap: () => onOpenCategory(category),
                );
              },
            ),
            const SizedBox(height: 20),
            _CategoryHelpStrip(onTap: onHelp),
          ],
        ),
      ),
    );
  }
}

class _CategoryActionButton extends StatelessWidget {
  const _CategoryActionButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onTap,
    icon: Icon(icon, size: 21),
    style: IconButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: const Color(0xFF3E2418),
      side: const BorderSide(color: Color(0xFFE2D4C2)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

class _MerchantCollectionCard extends StatelessWidget {
  const _MerchantCollectionCard({
    required this.name,
    required this.count,
    required this.color,
    required this.icon,
    required this.onTap,
  });
  final String name;
  final String count;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFBF8F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2D8CC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(icon, size: 28, color: const Color(0xFF5A2D1A)),
            ),
          ),
          const SizedBox(height: 13),
          Text(
            name,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.chevron_left,
                size: 16,
                color: Color(0xFF3E2418),
              ),
              const Spacer(),
              Text(
                count,
                style: const TextStyle(fontSize: 10, color: Color(0xFF806D61)),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _CategoryHelpStrip extends StatelessWidget {
  const _CategoryHelpStrip({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    decoration: BoxDecoration(
      color: const Color(0xFFF3EADB),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            minimumSize: const Size(0, 34),
          ),
          child: const Text('تواصل معنا', style: TextStyle(fontSize: 9)),
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'تحتاج مساعدة في الاختيار؟',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 3),
              Text(
                'فريق شوكولاتة ديلت يساعدك في اختيارك',
                style: TextStyle(fontSize: 9, color: Color(0xFF806D61)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 7),
        const Icon(Icons.help_outline, size: 18, color: Color(0xFF3E2418)),
      ],
    ),
  );
}

// ignore: unused_element
class _CategoryBrowserHeader extends StatelessWidget {
  const _CategoryBrowserHeader({required this.onBack, required this.onSearch});
  final VoidCallback onBack;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 76,
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_forward_rounded),
            style: IconButton.styleFrom(
              backgroundColor: colors.surface,
              foregroundColor: colors.onSurface,
              side: BorderSide(color: colors.outlineVariant),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          Expanded(
            child: Text(
              'كل صناع الشوكولاتة',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            onPressed: onSearch,
            icon: const Icon(Icons.search_rounded),
            style: IconButton.styleFrom(
              backgroundColor: colors.surface,
              foregroundColor: colors.onSurface,
              side: BorderSide(color: colors.outlineVariant),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryFilterChip extends StatelessWidget {
  const _CategoryFilterChip({required this.label, this.selected = false});
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: selected ? colors.primary : colors.surface,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected ? colors.onPrimary : colors.onSurfaceVariant,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ignore: unused_element
class _MakerDirectoryGrid extends StatelessWidget {
  const _MakerDirectoryGrid();

  static const names = [
    'كورونا',
    'كوفرتينا',
    'Corona Bonbon / Confectionery',
    'ميميكس',
    'Elvan Egypt',
    'Al Ahamdy Chocolate & Sweets',
    'Vienna for Sweets & Chocolate',
    'Dantte Chocolate',
    'mōko Chocolates',
    'House of Cocoa',
    'Mars',
    'Cadbury',
    'Nestlé',
    'Ferrero',
    'Lindt',
    'Mondelez',
    "Hershey's",
    'Patchi',
    "M&M's",
    'Galaxy',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: names.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 4,
        mainAxisExtent: 50,
      ),
      itemBuilder: (context, index) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: colors.secondaryContainer,
                borderRadius: BorderRadius.circular(6),
              ),
              child: index < 4
                  ? Padding(
                      padding: const EdgeInsets.all(3),
                      child: SvgPicture.asset(
                        'assets/assets/svg/Brand Symbol — Light Mode — SVG Vector.svg',
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                names[index],
                textAlign: TextAlign.right,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CategoryProductsPage extends StatelessWidget {
  const CategoryProductsPage({
    super.key,
    required this.catalog,
    required this.categoryId,
    required this.onBack,
    required this.onOpenProduct,
    required this.onCart,
  });
  final CatalogData? catalog;
  final String? categoryId;
  final VoidCallback onBack;
  final ValueChanged<ProductModel?> onOpenProduct;
  final VoidCallback onCart;

  @override
  Widget build(BuildContext context) {
    final apiProducts = (catalog?.products ?? const <ProductModel>[])
        .where(
          (product) => categoryId == null || product.category?.id == categoryId,
        )
        .toList();
    CategoryModel? category;
    for (final item in catalog?.categories ?? const <CategoryModel>[]) {
      if (item.id == categoryId) {
        category = item;
        break;
      }
    }
    final title = category == null
        ? 'شوكولاتة داكنة'
        : localCategoryName(context, category.name);
    final products = apiProducts;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 104),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CategoryProductsHeader(
              title: title,
              onBack: onBack,
              onCart: onCart,
            ),
            const SizedBox(height: 10),
            _CategoryProductsSearch(title: title),
            const SizedBox(height: 10),
            const _FlavorFilters(),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  '${products.length} منتجات',
                  style: const TextStyle(
                    color: Color(0xff806d60),
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.tune_rounded,
                  size: 14,
                  color: Color(0xff806d60),
                ),
                const SizedBox(width: 4),
                Text(
                  'الترتيب',
                  style: TextStyle(color: Color(0xff806d60), fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _CategoryProductGrid(
              products: products,
              onOpenProduct: onOpenProduct,
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryProductsHeader extends StatelessWidget {
  const _CategoryProductsHeader({
    required this.title,
    required this.onBack,
    required this.onCart,
  });
  final String title;
  final VoidCallback onBack;
  final VoidCallback onCart;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 76,
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_forward_rounded),
            style: IconButton.styleFrom(
              backgroundColor: colors.surface,
              foregroundColor: colors.onSurface,
              side: BorderSide(color: colors.outlineVariant),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            onPressed: onCart,
            icon: const Icon(Icons.shopping_cart_outlined),
            style: IconButton.styleFrom(
              backgroundColor: colors.surface,
              foregroundColor: colors.onSurface,
              side: BorderSide(color: colors.outlineVariant),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryProductsSearch extends StatelessWidget {
  const _CategoryProductsSearch({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 20, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'ابحث داخل $title',
              textAlign: TextAlign.right,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlavorFilters extends StatelessWidget {
  const _FlavorFilters();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    reverse: true,
    child: Row(
      children: [
        for (final entry in const [
          ('الكل', true),
          ('بندق', false),
          ('فستق', false),
          ('كراميل', false),
          ('70%+ كاكاو', false),
        ]) ...[
          _CategoryFilterChip(label: entry.$1, selected: entry.$2),
          const SizedBox(width: 8),
        ],
      ],
    ),
  );
}

class _CategoryProductGrid extends StatelessWidget {
  const _CategoryProductGrid({
    required this.products,
    required this.onOpenProduct,
  });
  final List<ProductModel> products;
  final ValueChanged<ProductModel?> onOpenProduct;

  @override
  Widget build(BuildContext context) => GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: products.length,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      mainAxisExtent: 316,
    ),
    itemBuilder: (context, index) {
      final product = products[index];
      return _CategoryProductCard(
        product: product,
        onTap: () => onOpenProduct(product),
      );
    },
  );
}

class _CategoryProductCard extends StatelessWidget {
  const _CategoryProductCard({required this.product, required this.onTap});
  final ProductModel product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 175,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    assetForImage(
                      product.image,
                      fallback: 'assets/chocolate-product-source.jpg',
                    ),
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xffbb7e32),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        product.requiresMinimumApproval
                            ? 'يحتاج اعتماد'
                            : 'متاح',
                        style: const TextStyle(
                          color: Color(0xff33170b),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: colors.surface.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.favorite_border,
                        size: 17,
                        color: colors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      product.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(
                          Icons.star,
                          size: 13,
                          color: Color(0xffbb7e32),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          product.rating > 0
                              ? product.rating.toStringAsFixed(1)
                              : '—',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 19,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${product.price} ج.م',
                          style: const TextStyle(
                            color: Color(0xff4b2616),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({
    super.key,
    required this.products,
    required this.loading,
    required this.onBack,
    required this.onOpenProduct,
    required this.onToggle,
    required this.onAdd,
  });

  final List<ProductModel> products;
  final bool loading;
  final VoidCallback onBack;
  final ValueChanged<ProductModel> onOpenProduct;
  final ValueChanged<ProductModel> onToggle;
  final ValueChanged<ProductModel> onAdd;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final title = tr(context, 'Favorites', 'المفضلة');
    return PageScroll(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: onBack,
              icon: Icon(
                Directionality.of(context) == TextDirection.ltr
                    ? Icons.arrow_back
                    : Icons.arrow_forward,
              ),
            ),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        if (loading)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (products.isEmpty)
          InfoCard(
            title: tr(context, 'No favorites yet', 'لا توجد منتجات مفضلة بعد'),
            subtitle: tr(
              context,
              'Tap the heart on any product to save it here.',
              'اضغط على القلب بجانب أي منتج لحفظه هنا.',
            ),
          )
        else
          ...products.map(
            (product) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                onTap: () => onOpenProduct(product),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    assetForImage(
                      product.image,
                      fallback: 'assets/dark-bars.png',
                    ),
                    width: 58,
                    height: 58,
                    fit: BoxFit.cover,
                  ),
                ),
                title: Text(
                  product.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  tr(context, '${product.price} EGP', '${product.price} ج.م'),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () => onAdd(product),
                      icon: Icon(
                        Icons.add_shopping_cart_outlined,
                        color: colors.primary,
                      ),
                    ),
                    IconButton(
                      onPressed: () => onToggle(product),
                      icon: Icon(Icons.favorite, color: colors.error),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class ProductPage extends StatelessWidget {
  const ProductPage({
    super.key,
    required this.product,
    required this.onBack,
    required this.onAdd,
    required this.isFavorite,
    required this.onFavorite,
  });
  final ProductModel? product;
  final VoidCallback onBack;
  final VoidCallback onAdd;
  final bool isFavorite;
  final VoidCallback? onFavorite;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final item = product;
    final price = item?.price ?? 415;
    final english = Directionality.of(context) == TextDirection.ltr;
    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 92),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 400,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      assetForImage(
                        item?.image,
                        fallback: 'assets/dark-bars.png',
                      ),
                      fit: BoxFit.cover,
                    ),
                    Positioned(
                      top: 16,
                      left: 20,
                      child: _ProductCircleButton(
                        icon: isFavorite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        onPressed: onFavorite ?? () {},
                      ),
                    ),
                    Positioned(
                      top: 16,
                      right: 20,
                      child: _ProductCircleButton(
                        icon: english ? Icons.arrow_back : Icons.arrow_forward,
                        onPressed: onBack,
                      ),
                    ),
                    Positioned(
                      bottom: 30,
                      right: 20,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Text(
                            tr(context, 'Save 85 EGP', 'وفّر 85 ج.م'),
                            style: TextStyle(
                              color: colors.onPrimary,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          item?.category?.name ??
                              tr(context, 'Dark chocolate', 'شوكولاتة داكنة'),
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          tr(context, '● Available', '● متوفر'),
                          style: TextStyle(
                            color: colors.tertiary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item?.title ?? 'ألواح شوكولاتة داكنة 70%',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        context,
                        '★ 4.8   ·   126 reviews   ·   500+ sold',
                        '★ 4.8   ·   126 تقييم   ·   تم بيع +500',
                      ),
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 13),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Text(
                          tr(context, '$price EGP', '$price ج.م'),
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 23,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Text(
                          tr(context, '500 EGP', '٥٠٠ ج.م'),
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 12,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Chip(
                          label: Text(
                            tr(context, '70% cocoa', 'كاكاو 70%'),
                            style: const TextStyle(fontSize: 9),
                          ),
                          backgroundColor: colors.surfaceContainerHighest,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                    const Divider(height: 38),
                    if ((item?.moq ?? 1) > 1)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          tr(
                            context,
                            'Minimum purchase: ${item?.moq ?? 1} pieces\n'
                                'Current quantity: 1\n'
                                'Add more pieces to continue checkout.',
                            'الحد الأدنى للشراء: ${item?.moq ?? 1} قطعة\n'
                                'الكمية الحالية: 1\n'
                                'أضف قطعًا أخرى للمتابعة.',
                          ),
                          style: TextStyle(
                            color: colors.onSurface,
                            fontSize: 12,
                            height: 1.6,
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    Text(
                      tr(context, 'About this product', 'عن المنتج'),
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item?.description ??
                          'ألواح شوكولاتة داكنة بمذاق كاكاو متوازن، ولمسات فاكهية خفيفة ونهاية ناعمة.\n'
                              'كاكاو 70% • 80 غ • عبوة قابلة للإغلاق',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                        height: 1.8,
                      ),
                      textAlign: english ? TextAlign.left : TextAlign.right,
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: () {},
                          child: Text(
                            tr(context, 'Visit maker', 'زيارة الصانع'),
                          ),
                        ),
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              tr(context, 'Sold by', 'يباع بواسطة'),
                              style: TextStyle(
                                fontSize: 10,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              'Choco Delight',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: colors.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: colors.tertiaryContainer,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.local_shipping_outlined,
                            color: colors.onTertiaryContainer,
                          ),
                          SizedBox(width: 10),
                          Text(
                            tr(
                              context,
                              'Free chilled delivery tomorrow',
                              'توصيل مبرد مجاني غدًا',
                            ),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            color: colors.surface,
            child: Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: item == null ? null : onAdd,
                    child: Text(tr(context, 'Buy now', 'اشترِ الآن')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: item == null ? null : onAdd,
                    icon: const Icon(Icons.shopping_bag_outlined, size: 20),
                    label: Text(tr(context, 'Add to cart', 'أضف للسلة')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProductCircleButton extends StatelessWidget {
  const _ProductCircleButton({required this.icon, required this.onPressed});
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: colors.primary, size: 20),
        ),
      ),
    );
  }
}

class _WholesaleMinimumNote extends StatelessWidget {
  const _WholesaleMinimumNote();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        tr(
          context,
          'Some items are below their minimum purchase quantity.\n'
              'Increase the quantity shown beside the item to continue.',
          'بعض المنتجات أقل من الحد الأدنى للشراء.\n'
              'زود الكمية الموضحة بجانب المنتج للمتابعة.',
        ),
        style: TextStyle(color: colors.primary, fontSize: 12, height: 1.6),
        textAlign: Directionality.of(context) == TextDirection.ltr
            ? TextAlign.left
            : TextAlign.right,
      ),
    );
  }
}

class CartPage extends StatelessWidget {
  const CartPage({
    super.key,
    required this.count,
    required this.items,
    required this.coupon,
    required this.couponError,
    required this.onBack,
    required this.onCheckout,
    required this.onQuantityChange,
    required this.onApplyCoupon,
  });
  final int count;
  final List<CartItem> items;
  final CouponResult? coupon;
  final String? couponError;
  final VoidCallback onBack;
  final VoidCallback onCheckout;
  final void Function(String productId, int delta) onQuantityChange;
  final Future<void> Function(String code, int subtotal) onApplyCoupon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isEnglish = Directionality.of(context) == TextDirection.ltr;
    final subtotal = items.fold(
      0,
      (total, item) => total + item.product.price * item.quantity,
    );
    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 105),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr(context, 'Shopping cart', 'سلة التسوق'),
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: onBack,
                    style: IconButton.styleFrom(
                      backgroundColor: colors.surface,
                      foregroundColor: colors.primary,
                    ),
                    icon: Icon(
                      isEnglish ? Icons.arrow_back : Icons.arrow_forward,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _CartSteps(isEnglish: isEnglish),
              const SizedBox(height: 18),
              if (count == 0 || items.isEmpty)
                const _CartEmptyState()
              else ...[
                _CartSectionTitle(
                  title: tr(context, 'Product details', 'تفاصيل المنتجات'),
                ),
                ...items.map(
                  (item) => _CartProductRow(
                    item: item,
                    onQuantityChange: onQuantityChange,
                  ),
                ),
                const SizedBox(height: 12),
                if (items.any((item) => item.quantity < item.product.moq))
                  const _WholesaleMinimumNote(),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.local_offer_outlined, color: colors.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          tr(
                            context,
                            'Have a discount coupon?',
                            'هل لديك كوبون خصم؟',
                          ),
                          style: TextStyle(color: colors.primary),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          final controller = TextEditingController();
                          showModalBottomSheet<void>(
                            context: context,
                            builder: (sheetContext) => Padding(
                              padding: const EdgeInsets.all(20),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: controller,
                                      decoration: InputDecoration(
                                        hintText: tr(
                                          context,
                                          'Enter coupon code',
                                          'أدخل كود الكوبون',
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  FilledButton(
                                    onPressed: () async {
                                      await onApplyCoupon(
                                        controller.text,
                                        subtotal,
                                      );
                                      if (sheetContext.mounted) {
                                        Navigator.pop(sheetContext);
                                      }
                                    },
                                    child: Text(tr(context, 'Apply', 'تطبيق')),
                                  ),
                                ],
                              ),
                            ),
                          ).whenComplete(controller.dispose);
                        },
                        child: Text(tr(context, 'Add', 'إضافة')),
                      ),
                    ],
                  ),
                ),
                if (coupon != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('تم تطبيق الكوبون ${coupon!.code} بنجاح.'),
                  ),
                if (couponError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      couponError!,
                      style: TextStyle(color: colors.error),
                    ),
                  ),
                const SizedBox(height: 18),
                _CheckoutSummary(
                  subtotal: subtotal,
                  discount: coupon?.discountAmount ?? 0,
                  delivery: 0,
                  total: subtotal - (coupon?.discountAmount ?? 0),
                ),
              ],
            ],
          ),
        ),
        if (count > 0 && items.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
              color: colors.surface,
              child: FilledButton(
                onPressed: onCheckout,
                child: Text(
                  tr(context, 'Continue to checkout', 'الانتقال للدفع'),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CartSteps extends StatelessWidget {
  const _CartSteps({required this.isEnglish});

  final bool isEnglish;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _CartStep(
          number: '1',
          label: isEnglish ? 'Cart' : 'السلة',
          active: true,
        ),
        Container(width: 46, height: 1, color: colors.outlineVariant),
        _CartStep(number: '2', label: isEnglish ? 'Review' : 'المراجعة'),
        Container(width: 46, height: 1, color: colors.outlineVariant),
        _CartStep(number: '3', label: isEnglish ? 'Confirmation' : 'التأكيد'),
      ],
    );
  }
}

class _CartStep extends StatelessWidget {
  const _CartStep({
    required this.number,
    required this.label,
    this.active = false,
  });
  final String number;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: active ? colors.primary : Colors.transparent,
          foregroundColor: active ? colors.onPrimary : colors.onSurfaceVariant,
          child: Text(number, style: const TextStyle(fontSize: 9)),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            color: active ? colors.primary : colors.onSurfaceVariant,
            fontSize: 9,
            fontWeight: active ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}

class _CartSectionTitle extends StatelessWidget {
  const _CartSectionTitle({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      title,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 16,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _CartProductRow extends StatelessWidget {
  const _CartProductRow({required this.item, required this.onQuantityChange});
  final CartItem item;
  final void Function(String productId, int delta) onQuantityChange;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              assetForImage(
                item.product.image,
                fallback: 'assets/dark-bars.png',
              ),
              width: 56,
              height: 60,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.product.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tr(
                    context,
                    '${item.product.price} EGP',
                    '${item.product.price} ج.م',
                  ),
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      onPressed: () => onQuantityChange(item.product.id, 1),
                      icon: const Icon(Icons.add_circle_outline),
                      iconSize: 18,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        '${item.quantity}',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    IconButton(
                      onPressed: () => onQuantityChange(item.product.id, -1),
                      icon: const Icon(Icons.remove_circle_outline),
                      iconSize: 18,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartEmptyState extends StatelessWidget {
  const _CartEmptyState();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 90),
      child: Column(
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Icon(
              Icons.shopping_bag_outlined,
              size: 42,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            tr(context, 'Your cart is empty', 'سلتك فارغة'),
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr(
              context,
              'Add your favorite chocolate products here to continue',
              'أضف منتجات الشوكولاتة المفضلة لتظهر هنا وتكمل طلبك',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({
    super.key,
    required this.onBack,
    required this.onAddress,
    required this.onPayment,
    required this.items,
    required this.checkoutConfigFuture,
    required this.coupon,
    required this.couponError,
    required this.address,
    required this.onApplyCoupon,
    required this.orderError,
    required this.orderLoading,
    required this.lastOrder,
    required this.onPlaceOrder,
  });
  final VoidCallback onBack;
  final VoidCallback onAddress;
  final VoidCallback onPayment;
  final List<CartItem> items;
  final Future<CheckoutConfig?> checkoutConfigFuture;
  final CouponResult? coupon;
  final String? couponError;
  final String address;
  final Future<void> Function(String code, int subtotal) onApplyCoupon;
  final String? orderError;
  final bool orderLoading;
  final OrderResult? lastOrder;
  final Future<void> Function() onPlaceOrder;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final couponController = TextEditingController();
  bool couponLoading = false;

  @override
  void dispose() {
    couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isEnglish = Directionality.of(context) == TextDirection.ltr;
    final subtotal = widget.items.fold(
      0,
      (total, item) => total + item.product.price * item.quantity,
    );
    final discount = widget.coupon?.discountAmount ?? 0;
    final wholesaleBlocked = widget.items.any(
      (item) => item.quantity < item.product.moq,
    );
    return FutureBuilder<CheckoutConfig?>(
      future: widget.checkoutConfigFuture,
      builder: (context, snapshot) {
        final config = snapshot.data;
        final delivery =
            config != null && subtotal >= config.freeDeliveryThreshold
            ? 0
            : config?.deliveryFee ?? 0;
        final total = subtotal - discount + delivery;
        return Directionality(
          textDirection: Directionality.of(context),
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 108),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr(context, 'Checkout', 'إتمام الطلب'),
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: widget.onBack,
                          style: IconButton.styleFrom(
                            backgroundColor: colors.surface,
                            foregroundColor: colors.primary,
                          ),
                          icon: Icon(
                            isEnglish ? Icons.arrow_back : Icons.arrow_forward,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _CheckoutSteps(isEnglish: isEnglish),
                    const SizedBox(height: 18),
                    const _CheckoutBrandCard(),
                    const SizedBox(height: 18),
                    _CheckoutSectionTitle(
                      title: tr(context, 'Delivery address', 'عنوان التوصيل'),
                    ),
                    _CheckoutActionCard(
                      icon: Icons.home_outlined,
                      title: tr(context, 'Home', 'المنزل'),
                      subtitle: widget.address.isEmpty
                          ? 'Add a delivery address'
                          : widget.address,
                      action: tr(context, 'Edit', 'تعديل'),
                      onTap: widget.onAddress,
                    ),
                    const SizedBox(height: 18),
                    _CheckoutSectionTitle(
                      title: tr(context, 'Payment method', 'طريقة الدفع'),
                    ),
                    _CheckoutActionCard(
                      icon: Icons.payments_outlined,
                      title: tr(
                        context,
                        'Cash on delivery',
                        'الدفع عند الاستلام',
                      ),
                      subtitle: tr(context, 'Free delivery', 'توصيل مجاني'),
                      action: tr(context, 'Change', 'تغيير'),
                      onTap: widget.onPayment,
                    ),
                    const SizedBox(height: 18),
                    _CheckoutSectionTitle(
                      title: tr(context, 'Order items', 'محتويات الطلب'),
                    ),
                    ...widget.items.map(
                      (item) => _CheckoutProductRow(item: item),
                    ),
                    const SizedBox(height: 12),
                    if (wholesaleBlocked) const _WholesaleMinimumNote(),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        border: Border.all(
                          color: colors.outlineVariant,
                          style: BorderStyle.solid,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.local_offer_outlined,
                            color: colors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              tr(
                                context,
                                'Have a discount coupon?',
                                'هل لديك كوبون خصم؟',
                              ),
                              style: TextStyle(
                                color: colors.primary,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => showModalBottomSheet<void>(
                              context: context,
                              isScrollControlled: true,
                              builder: (sheetContext) => Padding(
                                padding: EdgeInsets.fromLTRB(
                                  20,
                                  20,
                                  20,
                                  20 +
                                      MediaQuery.viewInsetsOf(sheetContext)
                                          .bottom,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: couponController,
                                        decoration: InputDecoration(
                                          hintText: tr(
                                            context,
                                            'Enter coupon code',
                                            'أدخل كود الكوبون',
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton(
                                      onPressed: couponLoading
                                          ? null
                                          : () async {
                                              setState(
                                                () => couponLoading = true,
                                              );
                                              await widget.onApplyCoupon(
                                                couponController.text,
                                                subtotal,
                                              );
                                              if (mounted) {
                                                setState(
                                                  () => couponLoading = false,
                                                );
                                              }
                                              if (sheetContext.mounted) {
                                                Navigator.pop(sheetContext);
                                              }
                                            },
                                      child: Text(
                                        tr(context, 'Apply', 'تطبيق'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            child: Text(tr(context, 'Add', 'إضافة')),
                          ),
                        ],
                      ),
                    ),
                    if (widget.coupon != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          tr(
                            context,
                            'Coupon ${widget.coupon!.code} applied.',
                            'تم تطبيق الكوبون ${widget.coupon!.code} بنجاح.',
                          ),
                          style: TextStyle(color: colors.tertiary),
                        ),
                      ),
                    if (widget.couponError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          widget.couponError!,
                          style: TextStyle(color: colors.error),
                        ),
                      ),
                    const SizedBox(height: 14),
                    _CheckoutSummary(
                      subtotal: subtotal,
                      discount: discount,
                      delivery: delivery,
                      total: total,
                    ),
                    if (widget.orderError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          widget.orderError!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                  ],
                ),
              ),
              if (widget.lastOrder == null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
                    color: colors.surface,
                    child: FilledButton(
                      onPressed: widget.orderLoading || wholesaleBlocked
                          ? null
                          : () async {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (dialogContext) => AlertDialog(
                                  title: Text(
                                    tr(context, 'Confirm order', 'تأكيد الطلب'),
                                  ),
                                  content: Text(
                                    tr(
                                      context,
                                      'Your order will be placed with cash on delivery.',
                                      'سيتم إرسال الطلب باستخدام الدفع عند الاستلام.',
                                    ),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, false),
                                      child: Text(
                                        tr(context, 'Cancel', 'إلغاء'),
                                      ),
                                    ),
                                    FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, true),
                                      child: Text(
                                        tr(context, 'Confirm', 'تأكيد'),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed == true) {
                                await widget.onPlaceOrder();
                              }
                            },
                      child: Text(
                        widget.orderLoading
                            ? tr(context, 'Placing order...', 'جارٍ الإرسال...')
                            : wholesaleBlocked
                            ? tr(
                                context,
                                'Place order — unavailable',
                                'تأكيد الطلب — غير متاح',
                              )
                            : tr(context, 'Place order', 'تأكيد الطلب'),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CheckoutSteps extends StatelessWidget {
  const _CheckoutSteps({required this.isEnglish});
  final bool isEnglish;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _CheckoutStep(
        number: '1',
        label: isEnglish ? 'Cart' : 'السلة',
        active: true,
      ),
      const SizedBox(width: 26, child: Divider()),
      _CheckoutStep(
        number: '2',
        label: isEnglish ? 'Review' : 'المراجعة',
        active: true,
      ),
      const SizedBox(width: 26, child: Divider()),
      _CheckoutStep(number: '3', label: isEnglish ? 'Confirm' : 'التأكيد'),
    ],
  );
}

class _CheckoutStep extends StatelessWidget {
  const _CheckoutStep({
    required this.number,
    required this.label,
    this.active = false,
  });
  final String number;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: active ? colors.primary : Colors.transparent,
          foregroundColor: active ? colors.onPrimary : colors.onSurfaceVariant,
          child: Text(number, style: const TextStyle(fontSize: 9)),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 9),
        ),
      ],
    );
  }
}

class _CheckoutBrandCard extends StatelessWidget {
  const _CheckoutBrandCard();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                'ك',
                style: TextStyle(
                  color: colors.primary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                tr(
                  context,
                  'Choco Delight chocolate selection',
                  'مختارات Choco Delight للشوكولاتة',
                ),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
              Text(
                tr(context, 'Free chilled delivery', 'توصيل مبرد مجاني'),
                style: TextStyle(color: colors.tertiary, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CheckoutSectionTitle extends StatelessWidget {
  const _CheckoutSectionTitle({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      title,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 16,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _CheckoutActionCard extends StatelessWidget {
  const _CheckoutActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            TextButton(onPressed: onTap, child: Text(action)),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 10,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(icon, color: colors.primary, size: 20),
          ],
        ),
      ),
    );
  }
}

class _CheckoutProductRow extends StatelessWidget {
  const _CheckoutProductRow({required this.item});
  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              assetForImage(
                item.product.image,
                fallback: 'assets/dark-bars.png',
              ),
              width: 80,
              height: 88,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.product.title,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  tr(
                    context,
                    '70% cocoa • 80 g • resealable pack',
                    'كاكاو 70% • 80 غ • عبوة قابلة للإغلاق',
                  ),
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tr(
                    context,
                    '${item.product.price} EGP',
                    '${item.product.price} ج.م',
                  ),
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    context,
                    'Quantity: ${item.quantity}',
                    'الكمية: ${item.quantity}',
                  ),
                  style: const TextStyle(fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  tr(
                    context,
                    'Minimum purchase: ${item.product.moq} pieces',
                    'الحد الأدنى للشراء: ${item.product.moq} قطعة',
                  ),
                  style: TextStyle(
                    color: item.quantity < item.product.moq
                        ? colors.error
                        : colors.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckoutSummary extends StatelessWidget {
  const _CheckoutSummary({
    required this.subtotal,
    required this.discount,
    required this.delivery,
    required this.total,
  });
  final int subtotal;
  final int discount;
  final int delivery;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isEnglish = Directionality.of(context) == TextDirection.ltr;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Align(
            alignment: isEnglish ? Alignment.centerLeft : Alignment.centerRight,
            child: Text(
              tr(context, 'Order summary', 'ملخص الطلب'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 14),
          _CheckoutSummaryRow(
            label: tr(context, 'Products', 'المنتجات'),
            value: tr(context, '$subtotal EGP', '$subtotal ج.م'),
          ),
          _CheckoutSummaryRow(
            label: tr(context, 'Discount', 'الخصم'),
            value: tr(context, '-$discount EGP', '-$discount ج.م'),
          ),
          _CheckoutSummaryRow(
            label: tr(context, 'Delivery', 'التوصيل'),
            value: delivery == 0
                ? tr(context, 'Free', 'مجاني')
                : tr(context, '$delivery EGP', '$delivery ج.م'),
            green: delivery == 0,
          ),
          const Divider(height: 25),
          _CheckoutSummaryRow(
            label: tr(context, 'Total', 'الإجمالي'),
            value: tr(context, '$total EGP', '$total ج.م'),
            strong: true,
          ),
        ],
      ),
    );
  }
}

class _CheckoutSummaryRow extends StatelessWidget {
  const _CheckoutSummaryRow({
    required this.label,
    required this.value,
    this.strong = false,
    this.green = false,
  });
  final String label;
  final String value;
  final bool strong;
  final bool green;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: strong ? colors.onSurface : colors.onSurfaceVariant,
              fontSize: strong ? 14 : 11,
              fontWeight: strong ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: green ? colors.tertiary : colors.onSurface,
              fontSize: strong ? 18 : 11,
              fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class AddressPage extends StatefulWidget {
  const AddressPage({
    super.key,
    required this.initialAddress,
    required this.token,
    required this.onBack,
    required this.onSave,
  });
  final String initialAddress;
  final String? token;
  final VoidCallback onBack;
  final ValueChanged<String> onSave;

  @override
  State<AddressPage> createState() => _AddressPageState();
}

class _AddressPageState extends State<AddressPage> {
  late final TextEditingController cityController;
  final streetController = TextEditingController();
  final buildingController = TextEditingController();
  final detailsController = TextEditingController();
  final addressService = AddressService();
  String? error;
  bool saving = false;
  String selectedLabel = 'المنزل';
  bool saveForLater = true;

  @override
  void initState() {
    super.initState();
    cityController = TextEditingController(text: widget.initialAddress);
    if (widget.token != null && widget.token!.isNotEmpty) loadSavedAddress();
  }

  Future<void> loadSavedAddress() async {
    try {
      final addresses = await addressService.fetchAddresses(widget.token!);
      if (!mounted || addresses.isEmpty) return;
      final saved = addresses.first;
      setState(() {
        cityController.text = saved.city;
        streetController.text = saved.street;
        buildingController.text = saved.building;
      });
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    }
  }

  Future<void> save() async {
    final city = cityController.text.trim();
    final street = streetController.text.trim();
    final building = buildingController.text.trim();
    if (city.isEmpty || street.isEmpty) {
      setState(() => error = 'المدينة والشارع مطلوبان.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      if (widget.token != null && widget.token!.isNotEmpty) {
        await addressService.saveAddress(
          label: 'Home',
          city: city,
          street: street,
          building: building,
          token: widget.token!,
        );
      }
      if (mounted) {
        widget.onSave(
          [city, street, building].where((part) => part.isNotEmpty).join(', '),
        );
      }
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    cityController.dispose();
    streetController.dispose();
    buildingController.dispose();
    detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 168),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'عنوان التوصيل',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: widget.onBack,
                  style: IconButton.styleFrom(
                    backgroundColor: colors.surface,
                    foregroundColor: colors.primary,
                  ),
                  icon: const Icon(Icons.arrow_forward),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              height: 300,
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(18),
                backgroundBlendMode: BlendMode.multiply,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [colors.surfaceContainerHighest, colors.surface],
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _AddressMapPainter(
                        color: colors.onSurface.withValues(alpha: 0.16),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.location_on, size: 56, color: colors.primary),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.onSurface,
                          borderRadius: BorderRadius.all(Radius.circular(8)),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Text(
                            'موقعك الحالي',
                            style: TextStyle(
                              color: colors.surface,
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -18),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'تفاصيل العنوان',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'تأكد من موقع الدبوس وأكمل البيانات',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _AddressInput(
                      controller: cityController,
                      hint: 'الرياض، حي النرجس',
                      icon: Icons.location_city_outlined,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _AddressInput(
                            controller: streetController,
                            hint: 'اسم الشارع',
                            icon: Icons.route_outlined,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _AddressInput(
                            controller: buildingController,
                            hint: 'رقم المبنى',
                            icon: Icons.business_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _AddressInput(
                      controller: detailsController,
                      hint: 'تفاصيل إضافية (اختياري)',
                      icon: Icons.notes_outlined,
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      children: ['المنزل', 'العمل', 'أخرى']
                          .map(
                            (label) => ChoiceChip(
                              label: Text(label),
                              selected: selectedLabel == label,
                              onSelected: (_) =>
                                  setState(() => selectedLabel = label),
                              selectedColor: colors.primary,
                              labelStyle: TextStyle(
                                color: selectedLabel == label
                                    ? colors.onPrimary
                                    : colors.onSurface,
                                fontSize: 10,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Checkbox(
                          value: saveForLater,
                          onChanged: (value) =>
                              setState(() => saveForLater = value ?? false),
                          activeColor: colors.primary,
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'حفظ العنوان',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              'استخدمه في الطلبات القادمة',
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          error!,
                          style: TextStyle(color: colors.error),
                        ),
                      ),
                    FilledButton(
                      onPressed: saving ? null : save,
                      child: Text(
                        saving ? 'جارٍ الحفظ...' : 'حفظ واستخدام العنوان',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressInput extends StatelessWidget {
  const _AddressInput({
    required this.controller,
    required this.hint,
    required this.icon,
  });
  final TextEditingController controller;
  final String hint;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      textAlign: TextAlign.right,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, size: 19, color: colors.onSurfaceVariant),
        filled: true,
        fillColor: colors.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
      ),
    );
  }
}

class _AddressMapPainter extends CustomPainter {
  _AddressMapPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final road = Paint()
      ..color = color
      ..strokeWidth = 5;
    for (var i = -2; i < 8; i++) {
      final offset = i * 72.0;
      canvas.drawLine(
        Offset(offset, 0),
        Offset(offset + size.height, size.height),
        road,
      );
      canvas.drawLine(
        Offset(0, offset),
        Offset(size.width, offset + size.width),
        road,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key, required this.onBack});
  final VoidCallback onBack;

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  String selectedMethod = 'cash';

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 104),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'طريقة الدفع',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: widget.onBack,
                      style: IconButton.styleFrom(
                        backgroundColor: colors.surface,
                        foregroundColor: colors.primary,
                      ),
                      icon: const Icon(Icons.arrow_forward),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: colors.tertiary,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'دفع آمن ومرن',
                              style: TextStyle(
                                color: colors.onSurface,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'اختر الطريقة المناسبة لإتمام طلبك بسهولة.',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'طرق الدفع المتاحة',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                _PaymentMethodCard(
                  icon: Icons.payments_outlined,
                  title: 'الدفع عند الاستلام',
                  subtitle: 'ادفع عند وصول الشوكولاتة إلى باب منزلك',
                  selected: selectedMethod == 'cash',
                  onTap: () => setState(() => selectedMethod = 'cash'),
                ),
                const SizedBox(height: 12),
                const _PaymentMethodCard(
                  icon: Icons.credit_card_outlined,
                  title: 'البطاقة البنكية',
                  subtitle: 'ستتوفر هذه الطريقة قريبًا',
                  disabled: true,
                ),
                const SizedBox(height: 12),
                const _PaymentMethodCard(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'المحفظة الإلكترونية',
                  subtitle: 'ستتوفر هذه الطريقة قريبًا',
                  disabled: true,
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lock_outline, color: colors.primary, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'لن يتم تحصيل أي مبلغ الآن. الدفع عند الاستلام يتم عند وصول طلبك.',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 11,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
              color: colors.surface,
              child: FilledButton(
                onPressed: selectedMethod.isEmpty ? null : widget.onBack,
                child: const Text('تأكيد طريقة الدفع'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentMethodCard extends StatelessWidget {
  const _PaymentMethodCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.selected = false,
    this.disabled = false,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool disabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final borderColor = selected ? colors.primary : colors.outlineVariant;
    return InkWell(
      onTap: disabled ? null : onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: disabled ? colors.surfaceContainerHighest : colors.surface,
          border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              disabled ? Icons.lock_outline : icon,
              color: disabled ? colors.onSurfaceVariant : colors.primary,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: disabled
                          ? colors.onSurfaceVariant
                          : colors.onSurface,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? colors.primary : colors.onSurfaceVariant,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

class AuthPage extends StatefulWidget {
  const AuthPage({
    super.key,
    required this.register,
    this.forgotPassword = false,
    required this.error,
    required this.onBack,
    required this.onSubmit,
    required this.onSwitch,
    this.onForgot,
  });
  final bool register;
  final bool forgotPassword;
  final String? error;
  final VoidCallback onBack;
  final void Function(String name, String email, String password) onSubmit;
  final VoidCallback onSwitch;
  final VoidCallback? onForgot;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool loading = false;
  bool consent = false;
  String? validationError;

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() => validationError = null);
    if (emailController.text.trim().isEmpty) {
      setState(() => validationError = 'أدخل البريد الإلكتروني.');
      return;
    }
    if (!widget.forgotPassword && passwordController.text.isEmpty) {
      setState(() => validationError = 'أدخل كلمة المرور.');
      return;
    }
    if (widget.register && nameController.text.trim().length < 2) {
      setState(() => validationError = 'أدخل الاسم الكامل.');
      return;
    }
    if (widget.register && !consent) {
      setState(
        () => validationError = 'وافق على الشروط وسياسة الخصوصية للمتابعة.',
      );
      return;
    }
    setState(() => loading = true);
    if (!widget.forgotPassword) {
      widget.onSubmit(
        nameController.text,
        emailController.text,
        passwordController.text,
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final heading = widget.forgotPassword
        ? 'هل نسيت كلمة المرور؟'
        : widget.register
        ? 'انضم إلى Choco Delight'
        : 'أهلًا بعودتك';
    final subtitle = widget.forgotPassword
        ? 'أدخل بريدك الإلكتروني وسنساعدك على استعادة حسابك.'
        : widget.register
        ? 'أنشئ حسابك واستمتع بعروض مصممة لك.'
        : 'أدخل بياناتك لمتابعة التسوق وإدارة طلباتك.';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 112),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 90,
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SvgPicture.asset(
                        Theme.of(context).brightness == Brightness.dark
                            ? 'assets/assets/svg/Primary Logo — Dark Mode — SVG Vector.svg'
                            : 'assets/assets/svg/Primary Logo — Light Mode — SVG Vector.svg',
                        width: 169,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onBack,
                    tooltip: 'رجوع',
                    style: IconButton.styleFrom(
                      backgroundColor: colors.surface,
                      foregroundColor: colors.primary,
                    ),
                    icon: const Icon(Icons.arrow_forward),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            if (!widget.forgotPassword)
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  height: 35,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    widget.register ? 'أهلًا بك معنا' : 'أهلًا بعودتك',
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Text(
              heading,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 23,
                height: 1.45,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 14,
                height: 1.8,
              ),
            ),
            const SizedBox(height: 30),
            if (widget.register) ...[
              _AuthInput(
                controller: nameController,
                label: 'الاسم الكامل',
                icon: Icons.person_outline,
              ),
              const SizedBox(height: 14),
              _AuthInput(
                controller: phoneController,
                label: 'رقم الجوال',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 14),
            ],
            _AuthInput(
              controller: emailController,
              label: 'البريد الإلكتروني',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
            ),
            if (!widget.forgotPassword) ...[
              const SizedBox(height: 14),
              _AuthInput(
                controller: passwordController,
                label: 'كلمة المرور',
                icon: Icons.lock_outline,
                obscureText: true,
              ),
            ],
            if (widget.register) ...[
              const SizedBox(height: 8),
              CheckboxListTile(
                value: consent,
                onChanged: (value) => setState(() => consent = value ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.trailing,
                title: Text(
                  'أوافق على الشروط وسياسة الخصوصية',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
            if (validationError != null || widget.error != null) ...[
              const SizedBox(height: 10),
              Text(
                validationError ?? widget.error!,
                style: TextStyle(color: colors.error),
              ),
            ],
            if (!widget.register && !widget.forgotPassword)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: widget.onForgot,
                  child: const Text('نسيت كلمة المرور؟'),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: loading ? null : submit,
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                loading
                    ? 'جارٍ التحميل...'
                    : widget.forgotPassword
                    ? 'إرسال رابط الاستعادة'
                    : widget.register
                    ? 'إنشاء الحساب'
                    : 'تسجيل الدخول',
              ),
            ),
            if (!widget.register && !widget.forgotPassword) ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.mail_outline, size: 20),
                label: const Text('المتابعة بالبريد الإلكتروني'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.onSurface,
                  minimumSize: const Size.fromHeight(46),
                  backgroundColor: colors.surface,
                  side: BorderSide(color: colors.outlineVariant),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextButton(
              onPressed: widget.onSwitch,
              child: Text(
                widget.forgotPassword
                    ? 'العودة إلى تسجيل الدخول'
                    : widget.register
                    ? 'لديك حساب بالفعل؟ تسجيل الدخول'
                    : 'إنشاء حساب',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthInput extends StatelessWidget {
  const _AuthInput({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
  });
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textAlign: TextAlign.right,
      decoration: InputDecoration(
        hintText: label,
        hintStyle: TextStyle(color: colors.onSurfaceVariant, fontSize: 16),
        prefixIcon: Icon(icon, size: 20, color: colors.onSurfaceVariant),
        filled: true,
        fillColor: colors.surfaceContainerHighest,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
      ),
    );
  }
}

class AccountPage extends StatelessWidget {
  const AccountPage({
    super.key,
    required this.user,
    required this.onBack,
    required this.onSignOut,
    required this.onOrders,
    required this.onLoyalty,
    required this.onAddresses,
    required this.onSettings,
    required this.onAdmin,
    required this.onFavorites,
    required this.onPaymentMethods,
    required this.onNotifications,
    required this.onHelp,
    required this.onEditProfile,
  });
  final AuthUser? user;
  final VoidCallback onBack;
  final VoidCallback onSignOut;
  final VoidCallback? onOrders;
  final VoidCallback? onLoyalty;
  final VoidCallback onAddresses;
  final VoidCallback onSettings;
  final VoidCallback? onAdmin;
  final VoidCallback onFavorites;
  final VoidCallback onPaymentMethods;
  final VoidCallback onNotifications;
  final VoidCallback onHelp;
  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = user?.name.isNotEmpty == true ? user!.name : 'Choco Delight';
    final email = user?.email.isNotEmpty == true
        ? user!.email
        : tr(context, 'Guest account', 'حساب زائر');
    final isEnglish = Directionality.of(context) == TextDirection.ltr;

    return PageScroll(
      children: [
        _ProfileHeader(onBack: onBack),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: colors.secondaryContainer,
                child: Text(
                  name.isEmpty ? 'S' : name[0].toUpperCase(),
                  style: TextStyle(
                    color: colors.onSecondaryContainer,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      email,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEditProfile,
                icon: const Icon(Icons.edit_outlined, size: 18),
                tooltip: isEnglish ? 'Edit profile' : 'تعديل الملف الشخصي',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: onLoyalty,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(Icons.hourglass_top_rounded, color: colors.onPrimary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEnglish
                            ? 'Choco Delight points balance'
                            : 'رصيد نقاط Choco Delight',
                        style: TextStyle(
                          color: colors.onPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isEnglish ? 'Pending approval' : 'في انتظار الاعتماد',
                        style: TextStyle(
                          color: colors.onPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.onPrimary),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _ProfileStat(
              label: isEnglish ? 'My orders' : 'طلباتي',
              value: '0',
              icon: Icons.receipt_long_outlined,
            ),
            const SizedBox(width: 8),
            _ProfileStat(
              label: isEnglish ? 'Favorites' : 'المفضلة',
              value: '12',
              icon: Icons.favorite_border,
            ),
            const SizedBox(width: 8),
            _ProfileStat(
              label: isEnglish ? 'Addresses' : 'العناوين',
              value: '2',
              icon: Icons.location_on_outlined,
            ),
          ],
        ),
        const SizedBox(height: 18),
        _ProfileListGroup(
          children: [
            _ProfileListItem(
              icon: Icons.receipt_long_outlined,
              label: isEnglish ? 'My orders' : 'طلباتي',
              subtitle: isEnglish
                  ? 'Track your recent orders'
                  : 'تابع طلباتك الأخيرة',
              onTap: onOrders,
            ),
            _ProfileListItem(
              icon: Icons.favorite_border,
              label: isEnglish ? 'Favorites' : 'المفضلة',
              subtitle: isEnglish
                  ? 'Products you liked'
                  : 'المنتجات التي أعجبتك',
              onTap: onFavorites,
            ),
            _ProfileListItem(
              icon: Icons.location_on_outlined,
              label: isEnglish ? 'Saved addresses' : 'العناوين المحفوظة',
              subtitle: isEnglish
                  ? 'Manage delivery addresses'
                  : 'إدارة عناوين التوصيل',
              onTap: onAddresses,
            ),
            _ProfileListItem(
              icon: Icons.credit_card_outlined,
              label: isEnglish ? 'Payment methods' : 'طرق الدفع',
              subtitle: isEnglish ? 'Cards and wallets' : 'البطاقات والمحافظ',
              onTap: onPaymentMethods,
            ),
            _ProfileListItem(
              icon: Icons.notifications_none,
              label: isEnglish ? 'Notifications' : 'الإشعارات',
              subtitle: isEnglish
                  ? 'Offers and order updates'
                  : 'العروض وتحديثات الطلبات',
              onTap: onNotifications,
            ),
            _ProfileListItem(
              icon: Icons.settings_outlined,
              label: isEnglish ? 'Settings' : 'الإعدادات',
              subtitle: isEnglish
                  ? 'Language, display and security'
                  : 'اللغة والمظهر والأمان',
              onTap: onSettings,
            ),
            _ProfileListItem(
              icon: Icons.help_outline,
              label: isEnglish ? 'Help and support' : 'المساعدة والدعم',
              subtitle: isEnglish
                  ? 'Get help with your account'
                  : 'احصل على مساعدة لحسابك',
              onTap: onHelp,
            ),
          ],
        ),
        if (onAdmin != null)
          _ProfileListGroup(
            children: [
              _ProfileListItem(
                icon: Icons.admin_panel_settings_outlined,
                label: isEnglish ? 'Admin dashboard' : 'لوحة الإدارة',
                subtitle: isEnglish
                    ? 'Sales, orders and users'
                    : 'المبيعات والطلبات والمستخدمون',
                onTap: onAdmin,
              ),
            ],
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: onSignOut,
          icon: const Icon(Icons.logout, size: 18),
          label: Text(tr(context, 'Sign out', 'تسجيل الخروج')),
        ),
      ],
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 50,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: IconButton(
          onPressed: onBack,
          tooltip: tr(context, 'Back', 'رجوع'),
          icon: const Icon(Icons.arrow_back),
          style: IconButton.styleFrom(
            backgroundColor: colors.surface,
            foregroundColor: colors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.control),
              side: BorderSide(color: colors.outlineVariant),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: colors.onSurfaceVariant),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 8, color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileListItem extends StatelessWidget {
  const _ProfileListItem({
    required this.icon,
    required this.label,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          children: [
            Icon(icon, color: colors.primary, size: 17),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(subtitle, style: const TextStyle(fontSize: 8)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: colors.onSurfaceVariant, size: 16),
          ],
        ),
      ),
    );
  }
}

class _ProfileListGroup extends StatelessWidget {
  const _ProfileListGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final border = Theme.of(context).colorScheme.outlineVariant;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface
                .withValues(alpha: 0.72),
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              for (var index = 0; index < children.length; index++) ...[
                children[index],
                if (index < children.length - 1)
                  Divider(height: 1, thickness: 1, color: border),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class OrdersPage extends StatefulWidget {
  const OrdersPage({
    super.key,
    required this.token,
    required this.onBack,
    required this.onDetails,
  });
  final String? token;
  final VoidCallback onBack;
  final ValueChanged<OrderDetails> onDetails;

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late Future<List<OrderDetails>> ordersFuture;
  var selectedTab = 0;

  @override
  void initState() {
    super.initState();
    ordersFuture = widget.token == null || widget.token!.isEmpty
        ? Future.value(const <OrderDetails>[])
        : OrderService().fetchOrders(widget.token!);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.token == null || widget.token!.isEmpty) {
      return _OrdersShell(
        onBack: widget.onBack,
        tabs: _OrdersTabs(
          selected: selectedTab,
          onChanged: (value) => setState(() => selectedTab = value),
        ),
        child: _OrdersEmptyState(
          title: tr(
            context,
            'Sign in to track your orders',
            'سجّل الدخول لمتابعة طلباتك',
          ),
          subtitle: tr(
            context,
            'Your previous orders and their status will appear here after signing in.',
            'ستظهر طلباتك السابقة وحالتها هنا بعد تسجيل الدخول.',
          ),
        ),
      );
    }
    return FutureBuilder<List<OrderDetails>>(
      future: ordersFuture,
      builder: (context, snapshot) {
        final colors = Theme.of(context).colorScheme;
        final orders = snapshot.data ?? const <OrderDetails>[];
        final activeOrders = orders
            .where((order) => !_isArchivedOrder(order))
            .toList();
        final previousOrders = orders.where(_isArchivedOrder).toList();
        final visibleOrders = selectedTab == 0 ? activeOrders : previousOrders;
        final child = snapshot.connectionState == ConnectionState.waiting
            ? Center(child: CircularProgressIndicator(color: colors.primary))
            : snapshot.hasError
            ? _OrdersEmptyState(
                title: tr(
                  context,
                  'Unable to load orders',
                  'تعذر تحميل الطلبات',
                ),
                subtitle: tr(
                  context,
                  'Please try again shortly.',
                  'حاول مرة أخرى بعد قليل.',
                ),
              )
            : visibleOrders.isEmpty
            ? _OrdersEmptyState(
                title: tr(
                  context,
                  selectedTab == 0 ? 'No active orders' : 'No previous orders',
                  selectedTab == 0
                      ? 'لا توجد طلبات نشطة'
                      : 'لا توجد طلبات سابقة',
                ),
                subtitle: tr(
                  context,
                  selectedTab == 0
                      ? 'Start shopping and your active orders will appear here.'
                      : 'Delivered orders will be archived here.',
                  selectedTab == 0
                      ? 'ابدأ التسوق وستظهر طلباتك النشطة هنا.'
                      : 'ستظهر الطلبات التي تم توصيلها هنا في الأرشيف.',
                ),
              )
            : Column(
                children: visibleOrders
                    .map(
                      (order) => _OrderCard(
                        order: order,
                        onTap: () => widget.onDetails(order),
                      ),
                    )
                    .toList(),
              );

        return _OrdersShell(
          onBack: widget.onBack,
          tabs: _OrdersTabs(
            selected: selectedTab,
            onChanged: (value) => setState(() => selectedTab = value),
          ),
          child: child,
        );
      },
    );
  }
}

bool _isArchivedOrder(OrderDetails order) {
  final status = order.status.trim().toUpperCase().replaceAll('-', '_');
  return status == 'DELIVERED' || status == 'COMPLETED' || status == 'ARCHIVED';
}

class _OrdersShell extends StatelessWidget {
  const _OrdersShell({
    required this.onBack,
    required this.child,
    required this.tabs,
  });

  final VoidCallback onBack;
  final Widget child;
  final Widget tabs;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final english = Directionality.of(context) == TextDirection.ltr;
    return Directionality(
      textDirection: english ? TextDirection.ltr : TextDirection.rtl,
      child: PageScroll(
        children: [
          TopBar(title: tr(context, 'My orders', 'طلباتي'), onBack: onBack),
          const SizedBox(height: 8),
          Text(
            tr(
              context,
              'Track your orders and view their details',
              'تابع حالة طلباتك واستعرض تفاصيلها',
            ),
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 18),
          tabs,
          const SizedBox(height: 14),
          child,
          const SizedBox(height: 14),
          _OrdersInfoBanner(),
        ],
      ),
    );
  }
}

class _OrdersTabs extends StatelessWidget {
  const _OrdersTabs({required this.selected, required this.onChanged});

  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          _OrdersTab(
            label: tr(context, 'Active', 'النشطة'),
            selected: selected == 0,
            onTap: () => onChanged(0),
          ),
          _OrdersTab(
            label: tr(context, 'Previous', 'السابقة'),
            selected: selected == 1,
            onTap: () => onChanged(1),
          ),
        ],
      ),
    );
  }
}

class _OrdersInfoBanner extends StatelessWidget {
  const _OrdersInfoBanner();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.secondaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, size: 17, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr(
                context,
                'All your chocolate selections in one place.',
                'كل اختيارات الشوكولاتة الخاصة بك في مكان واحد.',
              ),
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrdersTab extends StatelessWidget {
  const _OrdersTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? colors.surfaceContainerHighest
                : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final OrderDetails order;
  final VoidCallback onTap;

  Color get statusColor {
    switch (order.status.toUpperCase()) {
      case 'DELIVERED':
        return const Color(0xFF3D7B55);
      case 'CANCELLED':
        return const Color(0xFF9D3B2F);
      default:
        return const Color(0xFFB0753D);
    }
  }

  String statusLabel(BuildContext context) {
    switch (order.status.toUpperCase()) {
      case 'DELIVERED':
        return tr(context, 'Delivered', 'تم التوصيل');
      case 'CANCELLED':
        return tr(context, 'Cancelled', 'ملغي');
      case 'PROCESSING':
        return tr(context, 'Processing', 'قيد التجهيز');
      default:
        return tr(context, 'Under review', 'قيد المراجعة');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final first = order.items.isEmpty ? null : order.items.first;
    final progress = _orderStatusIndex(order.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.cake_outlined,
                  color: colors.primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      first?.title ??
                          tr(context, 'Chocolate order', 'طلب شوكولاتة'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${first?.quantity ?? order.items.length} ${tr(context, 'item(s)', 'منتج')}',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${order.total} EGP',
                style: TextStyle(
                  color: colors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '#${order.orderNo}',
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10),
              ),
              const Spacer(),
              _OrderStatusPill(status: order.status),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(4, (index) {
              final active = index <= progress;
              return Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: active ? colors.primary : colors.outlineVariant,
                        shape: BoxShape.circle,
                      ),
                    ),
                    if (index < 3)
                      Expanded(
                        child: Container(
                          height: 2,
                          color: index < progress
                              ? colors.primary
                              : colors.outlineVariant,
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onTap,
                  child: Text(tr(context, 'View details', 'عرض التفاصيل')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: onTap,
                  child: Text(tr(context, 'Track order', 'تتبع الطلب')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrdersEmptyState extends StatelessWidget {
  const _OrdersEmptyState({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final archived =
        subtitle.toLowerCase().contains('archived') ||
        subtitle.contains('الأرشيف');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 44, 24, 44),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: colors.secondaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              archived
                  ? Icons.inventory_2_outlined
                  : Icons.receipt_long_outlined,
              color: colors.primary,
              size: 38,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class OrderSuccessPage extends StatelessWidget {
  const OrderSuccessPage({
    super.key,
    required this.order,
    required this.onTrack,
    required this.onHome,
  });

  final OrderDetails? order;
  final VoidCallback onTrack;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final item = order;
    return Directionality(
      textDirection: Directionality.of(context),
      child: PageScroll(
        children: [
          const SizedBox(height: 28),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFDDF2E3),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, color: Color(0xFF3D7B55), size: 34),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              tr(context, 'Successful', 'تم بنجاح'),
              style: const TextStyle(
                color: Color(0xFF3D7B55),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              tr(context, 'Your order has been received', 'تم استلام طلبك'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              tr(
                context,
                'Thank you for your order. We will send you delivery updates.',
                'شكرًا لطلبك. سنرسل لك تحديثات التوصيل.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr(context, 'Order number', 'رقم الطلب'),
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    Text(
                      '#${item?.orderNo ?? ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(
                      Icons.local_shipping_outlined,
                      size: 18,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr(context, 'Estimated delivery', 'التوصيل المتوقع'),
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    Text(
                      tr(context, 'Tomorrow, 12–2 PM', 'غدًا، 12–2 ظهرًا'),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                if (item?.items.isNotEmpty == true) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: colors.secondaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.cake_outlined, color: colors.primary),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item!.items.first.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${item.total} EGP',
                        style: TextStyle(
                          color: colors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: onTrack,
            child: Text(tr(context, 'Track order', 'تتبع الطلب')),
          ),
          TextButton(
            onPressed: onHome,
            child: Text(tr(context, 'Back to home', 'العودة للرئيسية')),
          ),
        ],
      ),
    );
  }
}

class OrderDetailsPage extends StatelessWidget {
  const OrderDetailsPage({
    super.key,
    required this.order,
    required this.rtl,
    required this.onBack,
  });
  final OrderDetails? order;
  final bool rtl;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final item = order;
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: PageScroll(
        children: [
          _OrderDetailsTopBar(onBack: onBack),
          if (item == null)
            _OrderDetailsEmpty(rtl: rtl)
          else ...[
            _OrderDetailsHeader(order: item),
            const SizedBox(height: 14),
            _OrderStatusCard(status: item.status),
            const SizedBox(height: 14),
            Text(
              tr(context, 'Products', 'المنتجات'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            _OrderProductsCard(
              child: Column(
                children: item.items
                    .map((line) => _OrderLine(line: line))
                    .toList(),
              ),
            ),
            const SizedBox(height: 14),
            _OrderTotals(order: item),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.help_outline, size: 16),
              label: Text(tr(context, 'Need help?', 'تحتاج مساعدة؟')),
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderDetailsTopBar extends StatelessWidget {
  const _OrderDetailsTopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        IconButton(
          onPressed: onBack,
          tooltip: tr(context, 'Back', 'رجوع'),
          icon: const Icon(Icons.arrow_back),
          style: IconButton.styleFrom(
            backgroundColor: colors.surface,
            foregroundColor: colors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.control),
              side: BorderSide(color: colors.outlineVariant),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            tr(context, 'Order details', 'تفاصيل الطلب'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ),
        Text(
          tr(context, 'Help', 'مساعدة'),
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
        ),
      ],
    );
  }
}

class _OrderDetailsHeader extends StatelessWidget {
  const _OrderDetailsHeader({required this.order});

  final OrderDetails order;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(context, 'Order number', 'رقم الطلب'),
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
              ),
              const SizedBox(height: 4),
              Text(
                '#${order.orderNo}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        _OrderStatusPill(status: order.status),
      ],
    );
  }
}

class _OrderStatusCard extends StatelessWidget {
  const _OrderStatusCard({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final activeIndex = _orderStatusIndex(status);
    final steps = [
      (
        title: tr(context, 'Order confirmed', 'تم تأكيد الطلب'),
        subtitle: tr(context, 'Today, 12:45 AM', 'اليوم، 12:45 ص'),
      ),
      (
        title: tr(context, 'Preparing your order', 'جاري تجهيز طلبك'),
        subtitle: tr(
          context,
          'We are preparing your items',
          'نجهز منتجاتك الآن',
        ),
      ),
      (
        title: tr(context, 'Out for delivery', 'خرج للتوصيل'),
        subtitle: tr(
          context,
          'Your order is on its way',
          'طلبك في الطريق إليك',
        ),
      ),
      (
        title: tr(context, 'Delivered', 'تم التوصيل'),
        subtitle: tr(context, 'Enjoy your order', 'نتمنى لك تجربة شهية'),
      ),
    ];
    return _OrderProductsCard(
      child: Column(
        children: [
          for (var index = 0; index < steps.length; index++)
            _OrderTimelineStep(
              title: steps[index].title,
              subtitle: steps[index].subtitle,
              active: index <= activeIndex,
              current: index == activeIndex,
              last: index == steps.length - 1,
            ),
        ],
      ),
    );
  }
}

int _orderStatusIndex(String status) {
  switch (status.trim().toUpperCase()) {
    case 'DELIVERED':
      return 3;
    case 'SHIPPED':
    case 'OUT_FOR_DELIVERY':
    case 'OUT FOR DELIVERY':
      return 2;
    case 'PROCESSING':
    case 'PREPARING':
      return 1;
    case 'CONFIRMED':
    case 'PENDING':
    default:
      return 0;
  }
}

class _OrderStatusPill extends StatelessWidget {
  const _OrderStatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = switch (_orderStatusIndex(status)) {
      3 => tr(context, 'Delivered', 'تم التوصيل'),
      2 => tr(context, 'Shipped', 'خرج للتوصيل'),
      1 => tr(context, 'Preparing', 'جاري التجهيز'),
      _ => tr(context, 'Confirmed', 'تم التأكيد'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colors.primary,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _OrderTimelineStep extends StatelessWidget {
  const _OrderTimelineStep({
    required this.title,
    required this.subtitle,
    required this.active,
    required this.current,
    required this.last,
  });

  final String title;
  final String subtitle;
  final bool active;
  final bool current;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 26,
            child: Column(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: active
                        ? colors.primary
                        : colors.surfaceContainerHighest,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: active ? colors.primary : colors.outlineVariant,
                    ),
                  ),
                  child: Icon(
                    active ? Icons.check : Icons.circle,
                    size: active ? 13 : 5,
                    color: active ? colors.onPrimary : colors.onSurfaceVariant,
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: active ? colors.primary : colors.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: current ? FontWeight.w800 : FontWeight.w600,
                      color: active
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderProductsCard extends StatelessWidget {
  const _OrderProductsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: child,
    );
  }
}

class _OrderTotals extends StatelessWidget {
  const _OrderTotals({required this.order});

  final OrderDetails order;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(tr(context, 'Subtotal', 'الإجمالي الفرعي'))),
            Text('${order.total} EGP'),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                tr(context, 'Total', 'الإجمالي'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              '${order.total} EGP',
              style: TextStyle(
                color: colors.primary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OrderLine extends StatelessWidget {
  const _OrderLine({required this.line});

  final OrderLine line;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFF2E5D4),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.cake_outlined,
            color: Color(0xFF9A5E32),
            size: 22,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                line.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF4B342A),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                tr(
                  context,
                  'Quantity: ${line.quantity}',
                  'الكمية: ${line.quantity}',
                ),
                style: const TextStyle(color: Color(0xFF806D61), fontSize: 11),
              ),
            ],
          ),
        ),
        Text(
          '${line.unitPrice * line.quantity} ${tr(context, 'EGP', 'ج.م')}',
          style: const TextStyle(
            color: Color(0xFF532817),
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _OrderDetailsEmpty extends StatelessWidget {
  const _OrderDetailsEmpty({required this.rtl});

  final bool rtl;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 52),
    decoration: BoxDecoration(
      color: const Color(0xFFFFFCF7),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFFE1D1C0)),
    ),
    child: Column(
      children: [
        Icon(Icons.receipt_long_outlined, color: Color(0xFF6D3420), size: 52),
        SizedBox(height: 18),
        Text(
          tr(context, 'Order unavailable', 'الطلب غير متاح'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF332019),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 8),
        Text(
          tr(
            context,
            'No order was selected to display.',
            'لم يتم اختيار طلب لعرض تفاصيله.',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF806D61), fontSize: 13),
        ),
      ],
    ),
  );
}

class LoyaltyPage extends StatelessWidget {
  const LoyaltyPage({super.key, required this.token, required this.onBack});
  final String? token;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    if (token == null || token!.isEmpty) {
      return _LoyaltyShell(onBack: onBack, child: const _LoyaltyGuestState());
    }
    return FutureBuilder<LoyaltySummary>(
      future: LoyaltyService().fetchSummary(token!),
      builder: (context, snapshot) {
        final colors = Theme.of(context).colorScheme;
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _LoyaltyShell(
            onBack: onBack,
            child: Center(
              child: CircularProgressIndicator(color: colors.primary),
            ),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return _LoyaltyShell(
            onBack: onBack,
            child: const _LoyaltyMessage(
              icon: Icons.cloud_off_outlined,
              title: 'تعذر تحميل نقاط الولاء',
              subtitle: 'حاول مرة أخرى بعد قليل.',
            ),
          );
        }
        final summary = snapshot.data!;
        final progress = summary.target == 0
            ? 0.0
            : (summary.points / summary.target).clamp(0.0, 1.0);
        return _LoyaltyShell(
          onBack: onBack,
          child: _LoyaltyContent(
            summary: summary,
            progress: progress,
            onRedeem: () async {
              try {
                final reward = await LoyaltyService().redeem(token!);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'تم إنشاء كوبون خصم ${reward['discountPercent']}%: ${reward['code']}',
                      ),
                    ),
                  );
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('لا يمكن استبدال النقاط حالياً'),
                    ),
                  );
                }
              }
            },
          ),
        );
      },
    );
  }
}

class _LoyaltyShell extends StatelessWidget {
  const _LoyaltyShell({required this.onBack, required this.child});

  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: PageScroll(
        children: [
          TopBar(title: 'نقاط الولاء', onBack: onBack),
          const SizedBox(height: 8),
          Text(
            'اجمع النقاط واستبدلها بمكافآت لذيذة',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

class _LoyaltyGuestState extends StatelessWidget {
  const _LoyaltyGuestState();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const _LoyaltyMessage(
        icon: Icons.stars_outlined,
        title: 'سجّل الدخول لمتابعة نقاطك',
        subtitle: 'ستظهر نقاط الولاء والمكافآت الخاصة بك هنا.',
      ),
      const SizedBox(height: 16),
      const _LoyaltyCouponsEmpty(),
    ],
  );
}

class _LoyaltyContent extends StatelessWidget {
  const _LoyaltyContent({
    required this.summary,
    required this.progress,
    required this.onRedeem,
  });

  final LoyaltySummary summary;
  final double progress;
  final Future<void> Function() onRedeem;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'رصيد نقاط Choco Delight',
                style: TextStyle(
                  color: colors.onPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${summary.points}',
                    style: TextStyle(
                      color: colors.onPrimary,
                      fontSize: 42,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'نقطة',
                      style: TextStyle(color: colors.onPrimary, fontSize: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 9,
                  backgroundColor: colors.onPrimary.withValues(alpha: 0.18),
                  color: colors.onPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${summary.points} من ${summary.target} نقطة للمكافأة التالية',
                style: TextStyle(
                  color: colors.onPrimary.withValues(alpha: 0.76),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _LoyaltyPreviewCard(
          icon: Icons.info_outline,
          title: 'معاينة حالة: الرصيد غير متاح',
          subtitle: 'تظهر هذه الرسالة عند عدم توفر رصيد نقاط معتمد.',
          value: 'رصيد نقاطك قيد المراجعة',
        ),
        if (summary.points >= summary.target && summary.target > 0) ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onRedeem,
              icon: const Icon(Icons.redeem_outlined),
              label: Text(
                'استبدال النقاط بخصم ${summary.rewardDiscountPercent}%',
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        _LoyaltyPreviewCard(
          icon: Icons.redeem_outlined,
          title: 'المكافأة القادمة',
          subtitle: summary.rewardLabel.isEmpty
              ? 'استبدل نقاطك عند الوصول إلى الحد المطلوب.'
              : summary.rewardLabel,
          value: summary.memberOffersLabel.isEmpty
              ? 'لا توجد عروض معتمدة حاليًا'
              : summary.memberOffersLabel,
        ),
        if (summary.freeDeliveryEnabled) ...[
          const SizedBox(height: 14),
          _LoyaltyPreviewCard(
            icon: Icons.local_shipping_outlined,
            title: 'ميزة التوصيل المجاني مفعلة',
            subtitle: 'استمتع بالتوصيل المجاني مع مزايا الولاء.',
            value: 'متاح لهذا الحساب',
          ),
        ],
        const SizedBox(height: 18),
        const _LoyaltyCouponsEmpty(),
      ],
    );
  }
}

class _LoyaltyPreviewCard extends StatelessWidget {
  const _LoyaltyPreviewCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: colors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            subtitle,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              value,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoyaltyCouponsEmpty extends StatelessWidget {
  const _LoyaltyCouponsEmpty();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_offer_outlined, color: colors.primary, size: 20),
              SizedBox(width: 8),
              Text(
                'الكوبونات المتاحة',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            'لا توجد كوبونات ولاء معتمدة للعرض حاليًا.',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
          ),
          SizedBox(height: 6),
          Text(
            'ستظهر هنا الكوبونات الصادرة والمعتمدة فقط.',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _LoyaltyMessage extends StatelessWidget {
  const _LoyaltyMessage({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 42),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: colors.secondaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: colors.primary, size: 38),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

bool isAdministrator(AuthUser? user) {
  final role = user?.role.trim().toUpperCase();
  return role == 'ADMIN' || role == 'ADMINISTRATOR';
}

class SettingsInfoPage extends StatelessWidget {
  const SettingsInfoPage({
    super.key,
    required this.title,
    required this.icon,
    required this.paragraphs,
    required this.onBack,
  });

  final String title;
  final IconData icon;
  final List<String> paragraphs;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PageScroll(
      children: [
        TopBar(title: title, onBack: onBack),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Column(
            children: [
              Icon(icon, color: colors.primary, size: 34),
              const SizedBox(height: 16),
              for (final paragraph in paragraphs) ...[
                Text(
                  paragraph,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 14),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.token,
    required this.dark,
    required this.rtl,
    required this.notifications,
    required this.isAdmin,
    required this.onBack,
    required this.onTheme,
    required this.onLanguage,
    required this.onNotifications,
    required this.onPrivacy,
    required this.onSecurity,
    required this.onLocation,
    required this.onAdmin,
  });
  final String? token;
  final bool dark;
  final bool rtl;
  final bool notifications;
  final bool isAdmin;
  final VoidCallback onBack;
  final ValueChanged<bool> onTheme;
  final VoidCallback onLanguage;
  final ValueChanged<bool> onNotifications;
  final VoidCallback onPrivacy;
  final VoidCallback onSecurity;
  final VoidCallback onLocation;
  final VoidCallback onAdmin;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final service = PreferencesService();
  late bool dark;
  late bool rtl;
  late bool notifications;
  late String appearanceMode;
  bool hasLocalChanges = false;
  String? error;

  @override
  void initState() {
    super.initState();
    dark = widget.dark;
    rtl = widget.rtl;
    notifications = widget.notifications;
    appearanceMode = dark ? 'dark' : 'light';
    loadPreferences();
  }

  Future<void> loadPreferences() async {
    if (widget.token == null || widget.token!.isEmpty) return;
    try {
      final preferences = await service.fetch(widget.token!);
      if (!mounted) return;
      if (hasLocalChanges) return;
      setState(() {
        dark = preferences.theme == 'dark';
        appearanceMode = dark ? 'dark' : 'light';
        rtl = preferences.language == 'ar';
        notifications = preferences.notifications;
      });
      if (dark != widget.dark) widget.onTheme(dark);
      if (rtl != widget.rtl) widget.onLanguage();
      widget.onNotifications(notifications);
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    }
  }

  Future<void> save({String? theme, String? language, bool? alerts}) async {
    if (widget.token == null || widget.token!.isEmpty) return;
    try {
      await service.update(
        widget.token!,
        theme: theme,
        language: language,
        notifications: alerts,
      );
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    child: PageScroll(
      children: [
        _SettingsHeader(
          title: tr(context, 'Settings', 'الإعدادات'),
          onBack: widget.onBack,
        ),
        const SizedBox(height: 8),
        Text(
          tr(context, 'Preferences', 'التفضيلات'),
          style: const TextStyle(color: Color(0xFF806D61), fontSize: 13),
        ),
        if (error != null) ...[
          const SizedBox(height: 14),
          _SettingsNotice(
            message: tr(
              context,
              'Some preferences could not be synced.',
              'تعذر مزامنة بعض التفضيلات.',
            ),
          ),
        ],
        const SizedBox(height: 20),
        _SettingsPreferencesCard(
          rtl: rtl,
          dark: dark,
          appearanceMode: appearanceMode,
          notifications: notifications,
          onLanguageArabic: () {
            hasLocalChanges = true;
            if (!rtl) {
              setState(() => rtl = true);
              widget.onLanguage();
              save(language: 'ar');
            }
          },
          onLanguageEnglish: () {
            hasLocalChanges = true;
            if (rtl) {
              setState(() => rtl = false);
              widget.onLanguage();
              save(language: 'en');
            }
          },
          onTheme: (value) {
            setState(() => dark = value);
            widget.onTheme(value);
            save(theme: value ? 'dark' : 'light');
          },
          onAppearance: (mode) {
            hasLocalChanges = true;
            final nextDark =
                mode == 'dark' ||
                (mode == 'system' &&
                    MediaQuery.platformBrightnessOf(context) ==
                        Brightness.dark);
            setState(() {
              appearanceMode = mode;
              dark = nextDark;
            });
            widget.onTheme(nextDark);
            save(theme: nextDark ? 'dark' : 'light');
          },
          onNotifications: (value) {
            hasLocalChanges = true;
            setState(() => notifications = value);
            widget.onNotifications(value);
            save(alerts: value);
          },
        ),
        const SizedBox(height: 16),
        _SettingsSection(
          title: tr(context, 'Security and privacy', 'الأمان والخصوصية'),
          icon: Icons.shield_outlined,
          child: Column(
            children: [
              _SettingsLinkRow(
                icon: Icons.privacy_tip_outlined,
                title: tr(context, 'Privacy', 'الخصوصية'),
                onTap: widget.onPrivacy,
              ),
              const Divider(color: Color(0xFFE7D8C8), height: 22),
              _SettingsLinkRow(
                icon: Icons.lock_outline,
                title: tr(
                  context,
                  'Security and sign-in',
                  'الأمان وتسجيل الدخول',
                ),
                onTap: widget.onSecurity,
              ),
            ],
          ),
        ),
        if (widget.isAdmin) ...[
          const SizedBox(height: 16),
          _SettingsSection(
            title: tr(
              context,
              'Choco Delight management',
              'إدارة Choco Delight',
            ),
            icon: Icons.dashboard_outlined,
            child: _SettingsLinkRow(
              icon: Icons.dashboard_outlined,
              title: tr(context, 'Admin dashboard', 'لوحة الإدارة'),
              onTap: widget.onAdmin,
            ),
          ),
        ],
        const SizedBox(height: 16),
        _SettingsSection(
          title: tr(context, 'About Choco Delight', 'عن Choco Delight'),
          icon: Icons.info_outline,
          child: Column(
            children: [
              _SettingsLinkRow(
                icon: Icons.description_outlined,
                title: tr(context, 'About us', 'من نحن'),
              ),
              const Divider(color: Color(0xFFE7D8C8), height: 22),
              _SettingsLinkRow(
                icon: Icons.policy_outlined,
                title: tr(context, 'Privacy policy', 'سياسة الخصوصية'),
              ),
              const Divider(color: Color(0xFFE7D8C8), height: 22),
              _SettingsLinkRow(
                icon: Icons.help_outline,
                title: tr(context, 'Help and support', 'المساعدة والدعم'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        _SettingsBrandFooter(dark: dark),
      ],
    ),
  );
}

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 50,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconButton(
              onPressed: onBack,
              tooltip: tr(context, 'Back', 'رجوع'),
              icon: const Icon(Icons.arrow_back),
              style: IconButton.styleFrom(
                backgroundColor: colors.surface,
                foregroundColor: colors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.control),
                  side: BorderSide(color: colors.outlineVariant),
                ),
              ),
            ),
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _SettingsPreferencesCard extends StatelessWidget {
  const _SettingsPreferencesCard({
    required this.rtl,
    required this.dark,
    required this.appearanceMode,
    required this.notifications,
    required this.onLanguageArabic,
    required this.onLanguageEnglish,
    required this.onTheme,
    required this.onAppearance,
    required this.onNotifications,
  });

  final bool rtl;
  final bool dark;
  final String appearanceMode;
  final bool notifications;
  final VoidCallback onLanguageArabic;
  final VoidCallback onLanguageEnglish;
  final ValueChanged<bool> onTheme;
  final ValueChanged<String> onAppearance;
  final ValueChanged<bool> onNotifications;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SettingsSectionHeading(
            title: tr(context, 'Language', 'اللغة'),
            icon: Icons.language_outlined,
          ),
          const SizedBox(height: 10),
          Text(
            tr(context, 'App interface language', 'لغة واجهة التطبيق'),
            style: const TextStyle(color: Color(0xFF806D61), fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SettingsChoice(
                  label: 'العربية',
                  selected: rtl,
                  onTap: onLanguageArabic,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SettingsChoice(
                  label: 'English',
                  selected: !rtl,
                  onTap: onLanguageEnglish,
                ),
              ),
            ],
          ),
          const Divider(height: 30, color: Color(0xFFE7D8C8)),
          _SettingsSectionHeading(
            title: tr(context, 'Appearance', 'المظهر'),
            icon: Icons.dark_mode_outlined,
          ),
          const SizedBox(height: 2),
          Text(
            tr(
              context,
              'Light, dark, or system setting',
              'فاتح أو داكن أو إعداد النظام',
            ),
            style: const TextStyle(color: Color(0xFF806D61), fontSize: 12),
          ),
          const SizedBox(height: 12),
          _SettingsAppearanceChoice(
            value: appearanceMode,
            onChanged: onAppearance,
          ),
          const Divider(height: 30, color: Color(0xFFE7D8C8)),
          _SettingsInlineToggleRow(
            icon: Icons.notifications_none_outlined,
            title: tr(context, 'Order updates', 'تحديثات الطلبات'),
            subtitle: tr(
              context,
              'Offers and order updates',
              'العروض وتحديثات الطلبات',
            ),
            value: notifications,
            onChanged: onNotifications,
          ),
          const Divider(height: 30, color: Color(0xFFE7D8C8)),
          _SettingsLinkRow(
            icon: Icons.location_on_outlined,
            title: tr(context, 'Location', 'الموقع'),
            subtitle: tr(
              context,
              'Allow while using the app',
              'السماح أثناء استخدام التطبيق',
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionHeading extends StatelessWidget {
  const _SettingsSectionHeading({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, color: colors.primary, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _SettingsAppearanceChoice extends StatelessWidget {
  const _SettingsAppearanceChoice({
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          _SettingsAppearanceOption(
            label: tr(context, 'Light', 'فاتح'),
            selected: value == 'light',
            onTap: () => onChanged('light'),
          ),
          _SettingsAppearanceOption(
            label: tr(context, 'Dark', 'داكن'),
            selected: value == 'dark',
            onTap: () => onChanged('dark'),
          ),
          _SettingsAppearanceOption(
            label: tr(context, 'System', 'النظام'),
            selected: value == 'system',
            onTap: () => onChanged('system'),
          ),
        ],
      ),
    );
  }
}

class _SettingsAppearanceOption extends StatelessWidget {
  const _SettingsAppearanceOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsInlineToggleRow extends StatelessWidget {
  const _SettingsInlineToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, color: colors.onSurface, size: 20),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: Color(0xFF806D61), fontSize: 11),
              ),
            ],
          ),
        ),
        Switch.adaptive(value: value, onChanged: onChanged),
      ],
    );
  }
}

class _SettingsBrandFooter extends StatelessWidget {
  const _SettingsBrandFooter({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          SvgPicture.asset(
            dark
                ? 'assets/assets/svg/Primary Logo — Dark Mode — SVG Vector.svg'
                : 'assets/assets/svg/Primary Logo — Light Mode — SVG Vector.svg',
            height: 32,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 10),
          Text(
            tr(
              context,
              'Crafted with care for chocolate lovers.',
              'صُنع بحب لعشاق الشوكولاتة.',
            ),
            style: const TextStyle(color: Color(0xFF806D61), fontSize: 11),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'v1.0.0',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: colors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _SettingsChoice extends StatelessWidget {
  const _SettingsChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? colors.onPrimary : colors.onSurface,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _SettingsLinkRow extends StatelessWidget {
  const _SettingsLinkRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Row(
        children: [
          Icon(icon, color: colors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      color: Color(0xFF806D61),
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_left, color: colors.onSurfaceVariant, size: 20),
        ],
      ),
    );
  }
}

class _SettingsNotice extends StatelessWidget {
  const _SettingsNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: colors.primary, size: 18),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class MakersPage extends StatelessWidget {
  const MakersPage({super.key, required this.onBack, required this.onDetails});
  final VoidCallback onBack;
  final ValueChanged<String> onDetails;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<MakerDetails>>(
    future: MakerService().fetchMakers(),
    builder: (context, snapshot) {
      final makers = snapshot.data ?? const <MakerDetails>[];
      return PageScroll(
        children: [
          TopBar(title: tr(context, 'Makers', 'الصناع'), onBack: onBack),
          if (snapshot.connectionState == ConnectionState.waiting)
            InfoCard(
              title: tr(context, 'Loading makers...', 'جارٍ تحميل الصناع...'),
              subtitle: tr(
                context,
                'Please wait a moment.',
                'انتظر لحظة من فضلك.',
              ),
            )
          else if (snapshot.hasError)
            InfoCard(
              title: tr(context, 'Unable to load makers', 'تعذر تحميل الصناع'),
              subtitle: snapshot.error.toString(),
            )
          else if (makers.isEmpty)
            InfoCard(
              title: tr(context, 'No makers available', 'لا يوجد صناع متاحون'),
              subtitle: tr(
                context,
                'Makers will appear here when they are published.',
                'سيظهر الصناع هنا عند نشرهم.',
              ),
            )
          else
            ...makers.map(
              (maker) =>
                  _MakerCard(maker: maker, onTap: () => onDetails(maker.slug)),
            ),
        ],
      );
    },
  );
}

class MakerDetailsPage extends StatelessWidget {
  const MakerDetailsPage({
    super.key,
    required this.slug,
    required this.onBack,
    required this.onCategories,
    required this.onProduct,
  });
  final String? slug;
  final VoidCallback onBack;
  final VoidCallback onCategories;
  final ValueChanged<ProductModel?> onProduct;

  @override
  Widget build(BuildContext context) {
    if (slug == null || slug!.isEmpty) {
      return PageScroll(
        children: [
          TopBar(
            title: tr(context, 'Maker details', 'تفاصيل الصانع'),
            onBack: onBack,
          ),
          InfoCard(
            title: tr(context, 'Maker unavailable', 'الصانع غير متاح'),
            subtitle: tr(
              context,
              'No maker was selected.',
              'لم يتم اختيار صانع.',
            ),
          ),
        ],
      );
    }
    return FutureBuilder<MakerDetails>(
      future: MakerService().fetchMaker(slug!),
      builder: (context, snapshot) {
        final maker = snapshot.data;
        return PageScroll(
          children: [
            if (snapshot.connectionState == ConnectionState.waiting) ...[
              TopBar(
                title: tr(context, 'Maker details', 'تفاصيل الصانع'),
                onBack: onBack,
              ),
              InfoCard(
                title: tr(context, 'Loading maker...', 'جارٍ تحميل الصانع...'),
                subtitle: tr(
                  context,
                  'Please wait a moment.',
                  'انتظر لحظة من فضلك.',
                ),
              ),
            ] else if (snapshot.hasError) ...[
              TopBar(
                title: tr(context, 'Maker details', 'تفاصيل الصانع'),
                onBack: onBack,
              ),
              InfoCard(
                title: tr(context, 'Unable to load maker', 'تعذر تحميل الصانع'),
                subtitle: snapshot.error.toString(),
              ),
            ] else if (maker != null) ...[
              _MerchantDetailsView(
                maker: maker,
                onBack: onBack,
                onCategories: onCategories,
                onProduct: onProduct,
              ),
            ],
          ],
        );
      },
    );
  }
}

class _MerchantDetailsView extends StatelessWidget {
  const _MerchantDetailsView({
    required this.maker,
    required this.onBack,
    required this.onCategories,
    required this.onProduct,
  });

  final MakerDetails maker;
  final VoidCallback onBack;
  final VoidCallback onCategories;
  final ValueChanged<ProductModel?> onProduct;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final featured = maker.products.isEmpty ? null : maker.products.first;
    final description = maker.description.isEmpty
        ? tr(
            context,
            'Premium chocolate made from carefully selected ingredients. Discover balanced flavours crafted for every occasion.',
            'شوكولاتة فاخرة مصنوعة من مكونات مختارة بعناية. اكتشف نكهات متوازنة ومذاقات مناسبة لكل مناسبة.',
          )
        : maker.description;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MerchantCover(maker: maker, onBack: onBack),
        const SizedBox(height: 66),
        Row(
          children: [
            const Icon(Icons.star, size: 15, color: Color(0xFFC5842B)),
            const SizedBox(width: 5),
            Text(
              maker.rating <= 0 ? '4.8' : maker.rating.toStringAsFixed(1),
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Text(
          maker.tagline.isEmpty
              ? tr(
                  context,
                  'Chocolate made with care',
                  'شوكولاتة بالمحبة والاهتمام',
                )
              : maker.tagline,
          textAlign: TextAlign.end,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Text(
          description,
          textAlign: TextAlign.end,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: colors.onSurfaceVariant,
            height: 1.65,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 18),
        const _MerchantStats(),
        const SizedBox(height: 18),
        const _MerchantBenefits(),
        const SizedBox(height: 18),
        _MerchantPrimaryButton(
          label: tr(context, 'Browse maker categories', 'تصفح تصنيفات الصانع'),
          onTap: onCategories,
        ),
        const SizedBox(height: 27),
        Text(
          tr(context, 'Maker offers', 'عروض الصانع'),
          textAlign: TextAlign.end,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        const _MerchantCouponCard(),
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: Text(
                tr(context, 'Featured selection', 'اختيار مميز'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              tr(context, 'View all', 'عرض الكل'),
              style: TextStyle(color: colors.primary, fontSize: 12),
            ),
            const SizedBox(width: 3),
            Icon(Icons.chevron_left, color: colors.primary, size: 18),
          ],
        ),
        const SizedBox(height: 14),
        if (featured != null)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _MerchantFeaturedProduct(
              product: featured,
              onTap: () => onProduct(featured),
            ),
          )
        else
          InfoCard(
            title: tr(context, 'No products yet', 'لا توجد منتجات حالياً'),
            subtitle: tr(
              context,
              'Products from this maker will appear here.',
              'ستظهر منتجات هذا الصانع هنا عند توفرها.',
            ),
          ),
        const SizedBox(height: 22),
      ],
    );
  }
}

class _MerchantCover extends StatelessWidget {
  const _MerchantCover({required this.maker, required this.onBack});

  final MakerDetails maker;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 230,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Container(
              color: const Color(0xFFF0E9DF),
              child: maker.image == null || maker.image!.isEmpty
                  ? null
                  : Opacity(
                      opacity: .14,
                      child: Image.asset(
                        assetForImage(
                          maker.image,
                          fallback: 'assets/chocolate-product-source.jpg',
                        ),
                        fit: BoxFit.cover,
                      ),
                    ),
            ),
          ),
          PositionedDirectional(
            start: 22,
            top: 18,
            child: _MerchantIconButton(
              icon: Icons.favorite_border,
              onTap: () {},
            ),
          ),
          PositionedDirectional(
            end: 22,
            top: 18,
            child: _MerchantIconButton(
              icon: Icons.arrow_forward,
              onTap: onBack,
            ),
          ),
          PositionedDirectional(
            end: 25,
            bottom: -25,
            child: Container(
              width: 88,
              height: 58,
              decoration: BoxDecoration(
                color: const Color(0xFF512918),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(27),
                  topRight: Radius.circular(27),
                ),
                border: Border.all(color: Colors.white, width: 5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MerchantIconButton extends StatelessWidget {
  const _MerchantIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 42,
        height: 42,
        child: Icon(icon, color: const Color(0xFF3E2418), size: 22),
      ),
    ),
  );
}

class _MerchantStats extends StatelessWidget {
  const _MerchantStats();

  @override
  Widget build(BuildContext context) => Row(
    children: const [
      Expanded(
        child: _MerchantStat(value: '98%', label: 'رضا العملاء'),
      ),
      _MerchantDivider(),
      Expanded(
        child: _MerchantStat(value: '12K', label: 'عميل'),
      ),
      _MerchantDivider(),
      Expanded(
        child: _MerchantStat(value: '18', label: 'منتج'),
      ),
    ],
  );
}

class _MerchantDivider extends StatelessWidget {
  const _MerchantDivider();

  @override
  Widget build(BuildContext context) =>
      Container(height: 28, width: 1, color: const Color(0xFFE5D8CA));
}

class _MerchantStat extends StatelessWidget {
  const _MerchantStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 3),
      Text(
        label,
        style: const TextStyle(fontSize: 10, color: Color(0xFF806D61)),
      ),
    ],
  );
}

class _MerchantBenefits extends StatelessWidget {
  const _MerchantBenefits();

  @override
  Widget build(BuildContext context) => Row(
    children: const [
      Expanded(
        child: _MerchantBenefit(
          icon: Icons.local_shipping_outlined,
          label: 'توصيل سريع خلال 24 ساعة',
        ),
      ),
      SizedBox(width: 8),
      Expanded(
        child: _MerchantBenefit(
          icon: Icons.verified_user_outlined,
          label: 'جودة مضمونة',
        ),
      ),
    ],
  );
}

class _MerchantBenefit extends StatelessWidget {
  const _MerchantBenefit({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFE1F3E8),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 9, color: Color(0xFF4B9A72)),
          ),
        ),
        const SizedBox(width: 5),
        Icon(icon, size: 18, color: const Color(0xFF4B9A72)),
      ],
    ),
  );
}

class _MerchantPrimaryButton extends StatelessWidget {
  const _MerchantPrimaryButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF512918),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    ),
  );
}

class _MerchantCouponCard extends StatelessWidget {
  const _MerchantCouponCard();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF0D8),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFB86E2B)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'NOVA10',
            style: TextStyle(color: Color(0xFF9A581D), fontSize: 13),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              Text(
                'بانتظار الاعتماد',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
              ),
              SizedBox(height: 4),
              Text(
                'غير مفعل من قبل اعتماد الترويجي',
                style: TextStyle(color: Color(0xFF806D61), fontSize: 9),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MerchantFeaturedProduct extends StatelessWidget {
  const _MerchantFeaturedProduct({required this.product, required this.onTap});

  final ProductModel product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 184,
    child: Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                Image.asset(
                  assetForImage(
                    product.image,
                    fallback: 'assets/dark-bars.png',
                  ),
                  height: 168,
                  fit: BoxFit.cover,
                ),
                PositionedDirectional(
                  start: 10,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD89832),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'اختيار مميز',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  end: 10,
                  top: 10,
                  child: CircleAvatar(
                    radius: 15,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.favorite_border,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
              child: Text(
                product.title,
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Row(
                children: [
                  const Icon(Icons.star, size: 13, color: Color(0xFFC5842B)),
                  const SizedBox(width: 3),
                  const Text('4.9', style: TextStyle(fontSize: 10)),
                  const Spacer(),
                  Text(
                    '${product.price} ج.م',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFF512918),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.add, color: Colors.white, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MakerCard extends StatelessWidget {
  const _MakerCard({required this.maker, required this.onTap});

  final MakerDetails maker;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  assetForImage(
                    maker.image,
                    fallback: 'assets/chocolate-product-source.jpg',
                  ),
                  width: 78,
                  height: 78,
                  fit: BoxFit.cover,
                  semanticLabel: maker.name,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      maker.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      maker.tagline.isEmpty
                          ? tr(
                              context,
                              'Craft chocolate maker',
                              'صانع شوكولاتة حرفية',
                            )
                          : maker.tagline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      children: [
                        Text('${maker.rating.toStringAsFixed(1)} ★'),
                        Text(
                          tr(
                            context,
                            '${maker.products.length} products',
                            '${maker.products.length} منتجات',
                          ),
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

// Kept as a reusable fallback for future maker variants.
// ignore: unused_element
class _MakerHero extends StatelessWidget {
  const _MakerHero({required this.maker});

  final MakerDetails maker;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 190,
            child: Image.asset(
              assetForImage(
                maker.image,
                fallback: 'assets/chocolate-product-source.jpg',
              ),
              fit: BoxFit.cover,
              semanticLabel: maker.name,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  maker.name,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  maker.tagline.isEmpty
                      ? tr(
                          context,
                          'Craft chocolate maker',
                          'صانع شوكولاتة حرفية',
                        )
                      : maker.tagline,
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
                if (maker.description.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    maker.description,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ignore: unused_element
class _MakerStats extends StatelessWidget {
  const _MakerStats({required this.maker});

  final MakerDetails maker;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _MakerStat(
          label: tr(context, 'Rating', 'التقييم'),
          value: maker.rating.toStringAsFixed(1),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: _MakerStat(
          label: tr(context, 'Products', 'المنتجات'),
          value: '${maker.products.length}',
        ),
      ),
    ],
  );
}

class _MakerStat extends StatelessWidget {
  const _MakerStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}

// ignore: unused_element
class _MakerProductCard extends StatelessWidget {
  const _MakerProductCard({required this.product, required this.onTap});

  final ProductModel product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Image.asset(
            assetForImage(product.image, fallback: 'assets/dark-bars.png'),
            width: 96,
            height: 96,
            fit: BoxFit.cover,
            semanticLabel: product.title,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    product.description ??
                        tr(context, 'Chocolate product', 'منتج شوكولاتة'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${product.price} EGP',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class AdminPage extends StatefulWidget {
  const AdminPage({super.key, required this.token, required this.onBack});

  final String? token;
  final VoidCallback onBack;

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final service = AdminService();
  late Future<Map<String, dynamic>> dashboardFuture;
  Future<List<Map<String, dynamic>>>? listFuture;
  String section = 'dashboard';

  @override
  void initState() {
    super.initState();
    dashboardFuture = _loadDashboard();
  }

  Future<Map<String, dynamic>> _loadDashboard() {
    if (widget.token == null || widget.token!.isEmpty) {
      return Future.error(const ApiException('Authentication required', 401));
    }
    return service.dashboard(widget.token!);
  }

  void openList(String next) {
    openSection(next);
  }

  void openSection(String next) {
    setState(() {
      section = next;
      listFuture = switch (next) {
        'customers' => service.customers(widget.token!),
        'coupons' => service.coupons(widget.token!),
        'products' => service.products(widget.token!),
        _ => service.orders(widget.token!),
      };
      if (const {
        'makers',
        'categories',
        'payments',
        'delivery',
        'settings',
      }.contains(next)) {
        listFuture = null;
      }
    });
  }

  Future<void> _createCoupon() async {
    final codeController = TextEditingController();
    final valueController = TextEditingController();
    final minimumController = TextEditingController(text: '0');
    final limitController = TextEditingController(text: '1');
    var type = 'PERCENTAGE';
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr(context, 'Create coupon', 'إنشاء كوبون')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: codeController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: tr(context, 'Code', 'الكود'),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: InputDecoration(
                    labelText: tr(context, 'Discount type', 'نوع الخصم'),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'PERCENTAGE',
                      child: Text(tr(context, 'Percentage', 'نسبة مئوية')),
                    ),
                    DropdownMenuItem(
                      value: 'FIXED',
                      child: Text(tr(context, 'Fixed amount', 'مبلغ ثابت')),
                    ),
                  ],
                  onChanged: (value) => setDialogState(() => type = value!),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: valueController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: tr(context, 'Value', 'قيمة الخصم'),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: minimumController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: tr(
                      context,
                      'Minimum order',
                      'الحد الأدنى للطلب',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: limitController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: tr(context, 'Usage limit', 'حد الاستخدام'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(tr(context, 'Cancel', 'إلغاء')),
            ),
            FilledButton(
              onPressed: () async {
                final value = int.tryParse(valueController.text.trim());
                final minOrder = int.tryParse(minimumController.text.trim());
                final usageLimit = int.tryParse(limitController.text.trim());
                if (codeController.text.trim().length < 2 ||
                    value == null ||
                    value <= 0 ||
                    minOrder == null ||
                    usageLimit == null ||
                    (type == 'PERCENTAGE' && value > 100)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        tr(
                          context,
                          'Enter valid coupon details.',
                          'أدخل بيانات كوبون صحيحة.',
                        ),
                      ),
                    ),
                  );
                  return;
                }
                try {
                  await service.createCoupon(
                    widget.token!,
                    code: codeController.text.trim(),
                    type: type,
                    value: value,
                    minOrder: minOrder,
                    usageLimit: usageLimit,
                  );
                  if (dialogContext.mounted) Navigator.pop(dialogContext, true);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          tr(
                            context,
                            'Could not create coupon.',
                            'تعذر إنشاء الكوبون.',
                          ),
                        ),
                      ),
                    );
                  }
                }
              },
              child: Text(tr(context, 'Create', 'إنشاء')),
            ),
          ],
        ),
      ),
    );
    codeController.dispose();
    valueController.dispose();
    minimumController.dispose();
    limitController.dispose();
    if (created == true && mounted) {
      setState(() {
        section = 'coupons';
        listFuture = service.coupons(widget.token!);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(context, 'Coupon created.', 'تم إنشاء الكوبون.')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEnglish = Directionality.of(context) == TextDirection.ltr;
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final title = isEnglish ? 'Admin dashboard' : 'لوحة الإدارة';
    return PageScroll(
      children: [
        Row(
          children: [
            _AdminIconButton(
              asset: 'assets/figma/admin/icon5.svg',
              tooltip: tr(context, 'Back', 'رجوع'),
              onTap: widget.onBack,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: dark ? AppColors.onDark : const Color(0xFF2C1D15),
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 54),
            const _AdminLiveBadge(),
          ],
        ),
        if (section != 'dashboard') ...[
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 92,
                  child: _AdminNavButton(
                    label: isEnglish ? 'Overview' : 'نظرة عامة',
                    selected: section == 'dashboard',
                    onTap: () => setState(() => section = 'dashboard'),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 92,
                  child: _AdminNavButton(
                    label: isEnglish ? 'Orders' : 'الطلبات',
                    selected: section == 'orders',
                    onTap: () => openList('orders'),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 92,
                  child: _AdminNavButton(
                    label: isEnglish ? 'Customers' : 'العملاء',
                    selected: section == 'customers',
                    onTap: () => openList('customers'),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 92,
                  child: _AdminNavButton(
                    label: isEnglish ? 'Coupons' : 'الكوبونات',
                    selected: section == 'coupons',
                    onTap: () => openList('coupons'),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 92,
                  child: _AdminNavButton(
                    label: isEnglish ? 'Rules' : 'القواعد',
                    selected: section == 'rules',
                    onTap: () => setState(() => section = 'rules'),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (section == 'dashboard')
          FutureBuilder<Map<String, dynamic>>(
            future: dashboardFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return _AdminError(
                  message: isEnglish
                      ? 'Unable to load the admin dashboard.'
                      : 'تعذر تحميل لوحة الإدارة.',
                  onRetry: () =>
                      setState(() => dashboardFuture = _loadDashboard()),
                );
              }
              final metrics = Map<String, dynamic>.from(
                (snapshot.data?['metrics'] as Map?) ?? const {},
              );
              return _AdminOverview(
                metrics: metrics,
                isEnglish: isEnglish,
                colors: colors,
                onOrders: () => openList('orders'),
                onCustomers: () => openList('customers'),
                onCoupons: () => openList('coupons'),
                onSection: openSection,
              );
            },
          )
        else if (section == 'rules')
          _AdminRulesPanel(token: widget.token)
        else if (const {
          'makers',
          'categories',
          'payments',
          'delivery',
          'settings',
        }.contains(section))
          _AdminSimpleSection(section: section, isEnglish: isEnglish)
        else
          FutureBuilder<List<Map<String, dynamic>>>(
            future: listFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return _AdminError(
                  message: isEnglish
                      ? 'Unable to load this section.'
                      : 'تعذر تحميل هذا القسم.',
                  onRetry: () => openList(section),
                );
              }
              final items = snapshot.data ?? const <Map<String, dynamic>>[];
              if (items.isEmpty) {
                return _AdminError(
                  message: isEnglish
                      ? 'No records yet.'
                      : 'لا توجد بيانات بعد.',
                );
              }
              return Column(
                children: [
                  if (section == 'coupons')
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.icon(
                        onPressed: _createCoupon,
                        icon: const Icon(Icons.add),
                        label: Text(
                          tr(context, 'Create coupon', 'إنشاء كوبون'),
                        ),
                      ),
                    ),
                  if (section == 'coupons') const SizedBox(height: 10),
                  ...items.take(20).map((item) {
                    final name =
                        item['code'] ??
                        item['title'] ??
                        item['name'] ??
                        item['orderNo'] ??
                        item['id'] ??
                        '—';
                    final detail = section == 'coupons'
                        ? '${item['type'] == 'PERCENTAGE' ? '${item['value']}%' : '${item['value']} EGP'} • ${item['active'] == true ? tr(context, 'Active', 'نشط') : tr(context, 'Inactive', 'غير نشط')}'
                        : section == 'products'
                        ? '${item['price'] ?? 0} EGP • MOQ ${item['moq'] ?? 1}'
                        : item['email'] ??
                              item['status'] ??
                              '${item['total'] ?? ''} EGP';
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          section == 'orders'
                              ? Icons.receipt_long_outlined
                              : section == 'coupons'
                              ? Icons.local_offer_outlined
                              : Icons.person_outline,
                        ),
                        title: Text('$name'),
                        subtitle: Text('$detail'),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _AdminSimpleSection extends StatelessWidget {
  const _AdminSimpleSection({required this.section, required this.isEnglish});

  final String section;
  final bool isEnglish;

  @override
  Widget build(BuildContext context) {
    final labels = <String, (String, String, IconData)>{
      'makers': (
        isEnglish ? 'Makers' : 'الصنّاع',
        isEnglish
            ? 'Manage chocolate makers and suppliers.'
            : 'إدارة الصنّاع والموردين.',
        Icons.storefront_outlined,
      ),
      'categories': (
        isEnglish ? 'Categories' : 'الفئات',
        isEnglish
            ? 'Organize the store catalog categories.'
            : 'تنظيم فئات الكتالوج.',
        Icons.category_outlined,
      ),
      'payments': (
        isEnglish ? 'Payments' : 'المدفوعات',
        isEnglish
            ? 'Payment activity will appear here.'
            : 'ستظهر عمليات الدفع هنا.',
        Icons.credit_card_outlined,
      ),
      'delivery': (
        isEnglish ? 'Delivery' : 'التوصيل',
        isEnglish ? 'Delivery settings and policy.' : 'إعدادات وسياسة التوصيل.',
        Icons.local_shipping_outlined,
      ),
      'settings': (
        isEnglish ? 'Settings' : 'الإعدادات',
        isEnglish ? 'Store administration settings.' : 'إعدادات إدارة المتجر.',
        Icons.settings_outlined,
      ),
    };
    final item = labels[section]!;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 32),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          children: [
            Icon(item.$3, size: 42, color: colors.primary),
            const SizedBox(height: 14),
            Text(
              item.$1,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              item.$2,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

// Retained for a future compact admin layout.
// ignore: unused_element
class _AdminSectionDirectory extends StatelessWidget {
  const _AdminSectionDirectory({
    required this.metrics,
    required this.isEnglish,
    required this.colors,
    required this.onOpen,
    required this.onRules,
  });

  final Map<String, dynamic> metrics;
  final bool isEnglish;
  final ColorScheme colors;
  final ValueChanged<String> onOpen;
  final VoidCallback onRules;

  @override
  Widget build(BuildContext context) {
    final entries = [
      (
        'orders',
        Icons.receipt_long_outlined,
        isEnglish ? 'Orders' : 'الطلبات',
        isEnglish
            ? 'Review and update order status'
            : 'مراجعة الطلبات وتحديث حالتها',
        '${metrics['ordersToday'] ?? 0} ${isEnglish ? 'today' : 'اليوم'}',
      ),
      (
        'customers',
        Icons.people_outline,
        isEnglish ? 'Customers' : 'العملاء',
        isEnglish
            ? 'Accounts, activity and loyalty balances'
            : 'الحسابات والنشاط وأرصدة الولاء',
        '${metrics['totalCustomers'] ?? 0}',
      ),
      (
        'coupons',
        Icons.sell_outlined,
        isEnglish ? 'Coupons' : 'الكوبونات',
        isEnglish
            ? 'Create and manage discount codes'
            : 'إنشاء وإدارة أكواد الخصم',
        isEnglish ? 'Manage' : 'إدارة',
      ),
      (
        'rules',
        Icons.tune_outlined,
        isEnglish ? 'Store rules' : 'قواعد المتجر',
        isEnglish
            ? 'Loyalty rewards and minimum quantities'
            : 'نقاط الولاء والحد الأدنى للكميات',
        isEnglish ? 'Configure' : 'ضبط',
      ),
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isEnglish ? 'What do you want to manage?' : 'إيه اللي عايز تديره؟',
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 25,
              height: 1.12,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isEnglish
                ? 'Choose a workspace to continue.'
                : 'اختار القسم اللي عايز تدخل عليه.',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 14),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.insights_outlined,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEnglish ? 'Today at a glance' : 'ملخص اليوم',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${metrics['totalProducts'] ?? 0} ${isEnglish ? 'active products' : 'منتج نشط'}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${metrics['revenue'] ?? 0} EGP',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ...entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: colors.surface,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () =>
                      entry.$1 == 'rules' ? onRules() : onOpen(entry.$1),
                  child: Ink(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            entry.$2,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.$3,
                                style: TextStyle(
                                  color: colors.onSurface,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                entry.$4,
                                style: TextStyle(
                                  color: colors.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          entry.$5,
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Icon(
                          Directionality.of(context) == TextDirection.rtl
                              ? Icons.chevron_left
                              : Icons.chevron_right,
                          color: colors.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminRulesPanel extends StatefulWidget {
  const _AdminRulesPanel({required this.token});
  final String? token;

  @override
  State<_AdminRulesPanel> createState() => _AdminRulesPanelState();
}

class _AdminRulesPanelState extends State<_AdminRulesPanel> {
  final service = AdminService();
  late Future<Map<String, dynamic>> configFuture;
  late Future<List<Map<String, dynamic>>> productsFuture;
  final pointsPerUnit = TextEditingController();
  final rewardThreshold = TextEditingController();
  final rewardDiscount = TextEditingController();
  final rewardLabel = TextEditingController();
  bool saving = false;

  @override
  void initState() {
    super.initState();
    configFuture = service.loyaltyConfig(widget.token!);
    productsFuture = service.products(widget.token!);
  }

  @override
  void dispose() {
    pointsPerUnit.dispose();
    rewardThreshold.dispose();
    rewardDiscount.dispose();
    rewardLabel.dispose();
    super.dispose();
  }

  Future<void> saveConfig() async {
    final isEnglish = Directionality.of(context) == TextDirection.ltr;
    final perUnit = int.tryParse(pointsPerUnit.text);
    final threshold = int.tryParse(rewardThreshold.text);
    final discount = int.tryParse(rewardDiscount.text);
    if (perUnit == null ||
        perUnit <= 0 ||
        threshold == null ||
        threshold <= 0 ||
        discount == null ||
        discount < 1 ||
        discount > 100 ||
        rewardLabel.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEnglish
                ? 'Enter valid loyalty settings.'
                : 'أدخل إعدادات نقاط صحيحة',
          ),
        ),
      );
      return;
    }
    setState(() => saving = true);
    try {
      await service.updateLoyaltyConfig(widget.token!, {
        'pointsPerUnit': perUnit,
        'rewardThreshold': threshold,
        'rewardDiscountPercent': discount,
        'rewardLabel': rewardLabel.text.trim(),
        'freeDeliveryEnabled': true,
        'memberOffersLabel': 'every month',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEnglish ? 'Loyalty settings saved.' : 'تم حفظ إعدادات الولاء',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEnglish
                  ? 'Could not save loyalty settings.'
                  : 'تعذر حفظ إعدادات الولاء',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: configFuture,
    builder: (context, configSnapshot) {
      final isEnglish = Directionality.of(context) == TextDirection.ltr;
      if (configSnapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (configSnapshot.hasError) {
        return _AdminError(
          message: isEnglish
              ? 'Unable to load store rules.'
              : 'تعذر تحميل قواعد المتجر.',
        );
      }
      final config = configSnapshot.data!;
      if (pointsPerUnit.text.isEmpty) {
        pointsPerUnit.text = '${config['pointsPerUnit'] ?? 10}';
        rewardThreshold.text = '${config['rewardThreshold'] ?? 1500}';
        rewardDiscount.text = '${config['rewardDiscountPercent'] ?? 10}';
        rewardLabel.text = '${config['rewardLabel'] ?? '10% off'}';
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isEnglish ? 'Loyalty settings' : 'إعدادات نقاط الولاء',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            isEnglish
                ? 'Points are earned when an order becomes Delivered. Redemption creates a user-specific coupon.'
                : 'النقاط تُضاف عند تحويل الطلب إلى Delivered، والاستبدال ينشئ كوبوناً خاصاً بالمستخدم.',
          ),
          const SizedBox(height: 14),
          _AdminRuleField(
            controller: pointsPerUnit,
            label: isEnglish ? 'EGP per point' : 'كل كام جنيه = نقطة واحدة',
          ),
          _AdminRuleField(
            controller: rewardThreshold,
            label: isEnglish
                ? 'Points needed to redeem'
                : 'عدد النقاط المطلوبة للاستبدال',
          ),
          _AdminRuleField(
            controller: rewardDiscount,
            label: isEnglish
                ? 'Redemption discount %'
                : 'نسبة الخصم عند الاستبدال %',
          ),
          _AdminRuleField(
            controller: rewardLabel,
            label: isEnglish ? 'Reward description' : 'وصف المكافأة',
          ),
          FilledButton(
            onPressed: saving ? null : saveConfig,
            child: Text(
              saving
                  ? (isEnglish ? 'Saving...' : 'جاري الحفظ...')
                  : (isEnglish
                        ? 'Save loyalty settings'
                        : 'حفظ إعدادات الولاء'),
            ),
          ),
          const SizedBox(height: 26),
          Text(
            isEnglish
                ? 'Minimum quantity per product'
                : 'Minimum quantity لكل منتج',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: productsFuture,
            builder: (context, productsSnapshot) {
              if (productsSnapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (productsSnapshot.hasError) {
                return _AdminError(
                  message: isEnglish
                      ? 'Unable to load products.'
                      : 'تعذر تحميل المنتجات.',
                );
              }
              final products =
                  productsSnapshot.data ?? const <Map<String, dynamic>>[];
              if (products.isEmpty) {
                return _AdminError(
                  message: isEnglish ? 'No products found.' : 'لا توجد منتجات.',
                );
              }
              return Column(
                children: products
                    .map(
                      (product) => _AdminProductRuleCard(
                        token: widget.token!,
                        product: product,
                        onSaved: () => setState(
                          () =>
                              productsFuture = service.products(widget.token!),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      );
    },
  );
}

class _AdminRuleField extends StatelessWidget {
  const _AdminRuleField({required this.controller, required this.label});
  final TextEditingController controller;
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      keyboardType: TextInputType.number,
    ),
  );
}

class _AdminProductRuleCard extends StatefulWidget {
  const _AdminProductRuleCard({
    required this.token,
    required this.product,
    required this.onSaved,
  });
  final String token;
  final Map<String, dynamic> product;
  final VoidCallback onSaved;
  @override
  State<_AdminProductRuleCard> createState() => _AdminProductRuleCardState();
}

class _AdminProductRuleCardState extends State<_AdminProductRuleCard> {
  late final TextEditingController controller;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: '${widget.product['moq'] ?? 1}');
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final moq = int.tryParse(controller.text);
    if (moq == null || moq < 1) return;
    setState(() => saving = true);
    try {
      await AdminService().updateProduct(
        widget.token,
        '${widget.product['id']}',
        moq: moq,
      );
      widget.onSaved();
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Expanded(child: Text('${widget.product['title'] ?? '—'}')),
          SizedBox(
            width: 72,
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'MOQ'),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: saving ? null : save,
            icon: const Icon(Icons.save_outlined),
          ),
        ],
      ),
    ),
  );
}

// Kept as a reusable desktop-style overview for future admin layouts.
// ignore: unused_element
class _AdminOverview extends StatelessWidget {
  const _AdminOverview({
    required this.metrics,
    required this.isEnglish,
    required this.colors,
    required this.onOrders,
    required this.onCustomers,
    required this.onCoupons,
    required this.onSection,
  });

  final Map<String, dynamic> metrics;
  final bool isEnglish;
  final ColorScheme colors;
  final VoidCallback onOrders;
  final VoidCallback onCustomers;
  final VoidCallback onCoupons;
  final ValueChanged<String> onSection;

  String _value(String key, [String fallback = '—']) =>
      '${metrics[key] ?? fallback}';

  @override
  Widget build(BuildContext context) {
    final muted = colors.onSurfaceVariant;
    final surface = colors.surface;
    final raised = AppColors.surfaceRaisedLight;
    final ink = colors.onSurface;
    final sales = _value('totalSales', _value('revenue', '0'));
    final orders = _value('totalOrders', _value('ordersToday', '0'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEnglish
                      ? 'Welcome, Choco Delight Admin'
                      : 'مرحبًا، مدير Choco Delight',
                  style: TextStyle(color: muted, fontSize: 10),
                ),
                Text(
                  isEnglish ? 'Marketplace overview' : 'نظرة عامة على المتجر',
                  style: TextStyle(
                    color: ink,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                color: surface,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _AdminIcon(
                    asset: 'assets/figma/admin/icon1.svg',
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isEnglish ? 'Last 30 days' : 'آخر 30 يومًا',
                    style: TextStyle(
                      color: ink,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _AdminMetricCard(
              label: isEnglish ? 'Total sales' : 'إجمالي المبيعات',
              value: sales,
              icon: 'assets/figma/admin/icon3.svg',
            ),
            _AdminMetricCard(
              label: isEnglish ? 'Total orders' : 'إجمالي الطلبات',
              value: orders,
              icon: 'assets/figma/admin/icon4.svg',
            ),
            _AdminMetricCard(
              label: isEnglish ? 'Total users' : 'إجمالي المستخدمين',
              value: _value('totalUsers'),
              icon: 'assets/figma/admin/icon2.svg',
            ),
            _AdminMetricCard(
              label: isEnglish ? 'Total products' : 'إجمالي المنتجات',
              value: _value('totalProducts', '0'),
              icon: 'assets/figma/admin/icon10.svg',
            ),
          ],
        ),
        const SizedBox(height: 18),
        _AdminSectionCard(
          title: isEnglish ? 'Sales performance' : 'أداء المبيعات',
          trailing: '+12.8%',
          child: SizedBox(
            height: 126,
            child: CustomPaint(painter: _AdminChartPainter(colors.primary)),
          ),
        ),
        const SizedBox(height: 14),
        _AdminSectionCard(
          title: isEnglish ? 'Maker performance' : 'أداء الصنّاع',
          child: Column(
            children: [
              _AdminMakerRow(
                label: isEnglish ? 'Highest selling' : 'الأعلى مبيعًا',
                value: '1.37M EGP',
                color: raised,
              ),
              const SizedBox(height: 8),
              _AdminMakerRow(
                label: isEnglish ? 'Lowest selling' : 'الأقل مبيعًا',
                value: '178.08K EGP',
                color: const Color(0xFFE4F4ED),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _AdminSectionCard(
          title: isEnglish ? 'Marketplace insights' : 'رؤى المتجر',
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.9,
            children: [
              _AdminInsight(
                label: isEnglish
                    ? 'Best-selling category'
                    : 'الفئة الأكثر مبيعًا',
                value: 'Dark Chocolate',
              ),
              _AdminInsight(
                label: isEnglish
                    ? 'Lowest-selling product'
                    : 'المنتج الأقل مبيعًا',
                value: '85% dark chocolate bars',
              ),
              _AdminInsight(
                label: isEnglish ? 'Top user' : 'أفضل مستخدم',
                value: 'Mohamed Alotaibi',
              ),
              _AdminInsight(
                label: isEnglish ? 'Payment success rate' : 'نجاح الدفع',
                value: '98.6%',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _AdminSectionCard(
          title: isEnglish ? 'Platform management' : 'إدارة المنصة',
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 3.8,
            children: [
              _AdminManagementItem(
                label: isEnglish ? 'Makers' : 'الصنّاع',
                icon: 'assets/figma/admin/icon8.svg',
                onTap: () => onSection('makers'),
              ),
              _AdminManagementItem(
                label: isEnglish ? 'Chocolate products' : 'منتجات الشوكولاتة',
                icon: 'assets/figma/admin/icon4.svg',
                onTap: () => onSection('products'),
              ),
              _AdminManagementItem(
                label: isEnglish ? 'Categories' : 'الفئات',
                icon: 'assets/figma/admin/icon10.svg',
                onTap: () => onSection('categories'),
              ),
              _AdminManagementItem(
                label: isEnglish ? 'Orders' : 'الطلبات',
                icon: 'assets/figma/admin/icon7.svg',
                onTap: onOrders,
              ),
              _AdminManagementItem(
                label: isEnglish ? 'Users' : 'المستخدمون',
                icon: 'assets/figma/admin/icon2.svg',
                onTap: onCustomers,
              ),
              _AdminManagementItem(
                label: isEnglish ? 'Coupons' : 'الكوبونات',
                icon: 'assets/figma/admin/icon9.svg',
                onTap: onCoupons,
              ),
              _AdminManagementItem(
                label: isEnglish ? 'Payments' : 'المدفوعات',
                icon: 'assets/figma/admin/icon11.svg',
                onTap: () => onSection('payments'),
              ),
              _AdminManagementItem(
                label: isEnglish ? 'Delivery' : 'التوصيل',
                icon: 'assets/figma/admin/icon7.svg',
                onTap: () => onSection('delivery'),
              ),
              _AdminManagementItem(
                label: isEnglish ? 'Settings' : 'الإعدادات',
                icon: 'assets/figma/admin/icon6.svg',
                onTap: () => onSection('settings'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AdminIconButton extends StatelessWidget {
  const _AdminIconButton({
    required this.asset,
    required this.tooltip,
    required this.onTap,
  });
  final String asset;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: _AdminIcon(asset: asset),
      ),
    ),
  );
}

class _AdminIcon extends StatelessWidget {
  const _AdminIcon({required this.asset, this.size = 20});

  final String asset;
  final double size;

  IconData get _icon {
    switch (asset.split('/').last) {
      case 'icon1.svg':
        return Icons.calendar_today_outlined;
      case 'icon2.svg':
        return Icons.group_outlined;
      case 'icon3.svg':
        return Icons.account_balance_wallet_outlined;
      case 'icon4.svg':
        return Icons.receipt_long_outlined;
      case 'icon5.svg':
        return Icons.arrow_back;
      case 'icon6.svg':
        return Icons.settings_outlined;
      case 'icon7.svg':
        return Icons.local_shipping_outlined;
      case 'icon8.svg':
        return Icons.storefront_outlined;
      case 'icon9.svg':
        return Icons.chevron_right;
      case 'icon10.svg':
        return Icons.category_outlined;
      case 'icon11.svg':
        return Icons.credit_card_outlined;
      default:
        return Icons.circle_outlined;
    }
  }

  @override
  Widget build(BuildContext context) =>
      Icon(_icon, size: size, color: const Color(0xFF4B2616));
}

class _AdminLiveBadge extends StatelessWidget {
  const _AdminLiveBadge();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: const Color(0xFF2A794A),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 5),
      const Text(
        'Live',
        style: TextStyle(
          color: Color(0xFF2A794A),
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

class _AdminMetricCard extends StatelessWidget {
  const _AdminMetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final String icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surfaceRaisedLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: _AdminIcon(asset: icon),
        ),
        const Spacer(),
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _AdminSectionCard extends StatelessWidget {
  const _AdminSectionCard({
    required this.title,
    required this.child,
    this.trailing,
  });
  final String title;
  final Widget child;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (trailing != null)
              const Text(
                '+12.8%',
                style: TextStyle(color: Color(0xFF2A794A), fontSize: 9),
              ),
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}

class _AdminMakerRow extends StatelessWidget {
  const _AdminMakerRow({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 9))),
        Text(
          value,
          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _AdminInsight extends StatelessWidget {
  const _AdminInsight({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _AdminManagementItem extends StatelessWidget {
  const _AdminManagementItem({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final String icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(9),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          _AdminIcon(asset: icon),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9),
            ),
          ),
          const _AdminIcon(asset: 'assets/figma/admin/icon9.svg', size: 16),
        ],
      ),
    ),
  );
}

class _AdminChartPainter extends CustomPainter {
  _AdminChartPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.9);
    final values = [0.32, 0.54, 0.26, 0.68, 0.45, 0.77, 0.6];
    final width = size.width / values.length;
    for (var i = 0; i < values.length; i++) {
      final left = i * width + width * 0.3;
      final top = size.height - values[i] * size.height;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, width * 0.4, size.height - top),
          const Radius.circular(3),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AdminChartPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _AdminNavButton extends StatelessWidget {
  const _AdminNavButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      backgroundColor: selected
          ? Theme.of(context).colorScheme.primaryContainer
          : null,
      minimumSize: const Size.fromHeight(44),
    ),
    child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
  );
}

class _AdminError extends StatelessWidget {
  const _AdminError({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: Text(tr(context, 'Retry', 'إعادة المحاولة')),
            ),
          ],
        ],
      ),
    ),
  );
}

class Header extends StatelessWidget {
  const Header({
    super.key,
    required this.onToggleTheme,
    required this.onToggleLanguage,
    required this.onAccount,
  });
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleLanguage;
  final VoidCallback onAccount;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            dark
                ? 'assets/assets/svg/Primary Logo — Dark Mode — SVG Vector.svg'
                : 'assets/assets/svg/Primary Logo — Light Mode — SVG Vector.svg',
            width: 128,
          ),
          const Spacer(),
          _HeaderAction(
            icon: Icons.person_outline,
            tooltip: tr(context, 'Account', 'الحساب'),
            onPressed: onAccount,
          ),
          _HeaderAction(
            icon: Icons.language,
            tooltip: tr(context, 'Change language', 'تغيير اللغة'),
            onPressed: onToggleLanguage,
          ),
          _HeaderAction(
            icon: Icons.brightness_6_outlined,
            tooltip: tr(context, 'Change theme', 'تغيير المظهر'),
            onPressed: onToggleTheme,
            color: colorScheme.primary,
          ),
        ],
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, color: color ?? colors.onSurfaceVariant, size: 21),
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
      ),
      constraints: const BoxConstraints.tightFor(width: 42, height: 42),
      padding: EdgeInsets.zero,
    );
  }
}

class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.title, required this.onBack});
  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            tooltip: tr(context, 'Back', 'رجوع'),
            icon: const Icon(Icons.arrow_back),
            style: IconButton.styleFrom(
              backgroundColor: colors.surface,
              foregroundColor: colors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.control),
                side: BorderSide(color: colors.outlineVariant),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.start,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 46),
        ],
      ),
    );
  }
}

class _FloatingCartButton extends StatelessWidget {
  const _FloatingCartButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: colors.primary,
          borderRadius: BorderRadius.circular(14),
          elevation: 5,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.shopping_cart_outlined,
                color: Colors.white,
                size: 21,
              ),
            ),
          ),
        ),
        if (count > 0)
          Positioned(
            right: -3,
            top: -5,
            child: Container(
              width: 16,
              height: 16,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFD99B4A),
                shape: BoxShape.circle,
                border: Border.all(color: colors.surface, width: 2),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class BottomNav extends StatelessWidget {
  const BottomNav({
    super.key,
    required this.screen,
    required this.authUser,
    required this.onNavigate,
  });
  final AppScreen screen;
  final AuthUser? authUser;
  final ValueChanged<AppScreen> onNavigate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final selectedIndex = switch (screen) {
      AppScreen.categories ||
      AppScreen.categoryProducts ||
      AppScreen.makers ||
      AppScreen.makerDetails => 1,
      AppScreen.orders || AppScreen.orderDetails => 2,
      AppScreen.account ||
      AppScreen.signIn ||
      AppScreen.createAccount ||
      AppScreen.loyalty ||
      AppScreen.settings => 3,
      _ => 0,
    };
    final items = [
      (
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
        label: tr(context, 'Home', 'الرئيسية'),
        destination: AppScreen.home,
      ),
      (
        icon: Icons.storefront_outlined,
        selectedIcon: Icons.storefront,
        label: tr(context, 'Companies', 'الشركات'),
        destination: AppScreen.makers,
      ),
      (
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long,
        label: tr(context, 'My orders', 'طلباتي'),
        destination: AppScreen.orders,
      ),
      (
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
        label: tr(context, 'Profile', 'حسابي'),
        destination: authUser == null ? AppScreen.signIn : AppScreen.account,
      ),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                color: colorScheme.surface.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: colorScheme.onSurface.withValues(alpha: 0.08),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  for (var index = 0; index < items.length; index++)
                    Expanded(
                      child: _BottomNavItem(
                        icon: index == selectedIndex
                            ? items[index].selectedIcon
                            : items[index].icon,
                        label: items[index].label,
                        selected: index == selectedIndex,
                        badge: 0,
                        color: colorScheme.primary,
                        onPressed: () => onNavigate(items[index].destination),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.badge,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final int badge;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final foreground = selected ? color : muted;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 22,
                height: 2,
                decoration: BoxDecoration(
                  color: selected ? color : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 22,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(icon, color: foreground, size: 18),
                    if (badge > 0)
                      Positioned(
                        top: -5,
                        right: -12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          constraints: const BoxConstraints(minWidth: 18),
                          height: 18,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Text(
                            '$badge',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onPrimary,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: foreground,
                  fontSize: 8,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PageScroll extends StatelessWidget {
  const PageScroll({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children
          .map(
            (child) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: child,
            ),
          )
          .toList(),
    ),
  );
}

class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.onChanged,
    this.onTap,
    this.autofocus = false,
  });

  final ValueChanged<String> onChanged;
  final VoidCallback? onTap;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextField(
    autofocus: autofocus,
    onTap: onTap,
    onChanged: onChanged,
    decoration: InputDecoration(
      prefixIcon: const Icon(Icons.search),
      hintText: tr(context, 'Search chocolate', 'ابحث عن شوكولاتة'),
    ),
  );
}

class SearchPage extends StatelessWidget {
  const SearchPage({
    super.key,
    required this.catalog,
    required this.query,
    required this.onBack,
    required this.onSearch,
    required this.onOpenProduct,
  });

  final CatalogData? catalog;
  final String query;
  final VoidCallback onBack;
  final ValueChanged<String> onSearch;
  final ValueChanged<ProductModel?> onOpenProduct;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final normalizedQuery = query.trim().toLowerCase();
    final products = (catalog?.products ?? const <ProductModel>[])
        .where(
          (product) =>
              normalizedQuery.isEmpty ||
              product.title.toLowerCase().contains(normalizedQuery) ||
              (product.description ?? '').toLowerCase().contains(
                normalizedQuery,
              ),
        )
        .toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'ما التصنيف الذي تبحث عنه؟',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _SearchIconButton(icon: Icons.arrow_forward, onPressed: onBack),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              autofocus: true,
              onChanged: onSearch,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'ابحث عن شوكولاتة، نكهة أو صانع',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: colors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 22),
            if (normalizedQuery.isEmpty) ...[
              Text(
                'استكشف حسب النوع',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SearchCategoryChip(
                    label: 'ألواح داكنة',
                    icon: Icons.grid_view_rounded,
                  ),
                  _SearchCategoryChip(
                    label: 'ترافل',
                    icon: Icons.circle_outlined,
                  ),
                  _SearchCategoryChip(
                    label: 'برالين',
                    icon: Icons.diamond_outlined,
                  ),
                  _SearchCategoryChip(
                    label: 'هدايا',
                    icon: Icons.card_giftcard_outlined,
                  ),
                  _SearchCategoryChip(
                    label: 'مكسرات',
                    icon: Icons.scatter_plot_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 28),
              const _SearchEmptyState(),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'نتائج البحث',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${products.length} منتج',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (products.isEmpty)
                const _SearchNoResults()
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: products.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: .72,
                  ),
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return ProductCard(
                      title: product.title,
                      price: '${product.price} EGP',
                      image: assetForImage(
                        product.image,
                        fallback: 'assets/chocolate-product-source.jpg',
                      ),
                      onTap: () => onOpenProduct(product),
                    );
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SearchIconButton extends StatelessWidget {
  const _SearchIconButton({required this.icon, required this.onPressed});
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: colors.surface,
        foregroundColor: colors.primary,
      ),
      icon: Icon(icon),
    );
  }
}

class _SearchCategoryChip extends StatelessWidget {
  const _SearchCategoryChip({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Chip(
      avatar: Icon(icon, size: 16, color: colors.primary),
      label: Text(label),
      backgroundColor: colors.surface,
      side: BorderSide(color: colors.outlineVariant),
    );
  }
}

class _SearchEmptyState extends StatelessWidget {
  const _SearchEmptyState();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Icon(Icons.search_rounded, size: 42, color: colors.primary),
          SizedBox(height: 12),
          Text(
            'اكتب ما تبحث عنه',
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'سنساعدك في العثور على الشوكولاتة المناسبة لك.',
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _SearchNoResults extends StatelessWidget {
  const _SearchNoResults();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 70),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, size: 44, color: colors.primary),
          const SizedBox(height: 12),
          Text(
            'لم نجد نتائج مطابقة',
            style: TextStyle(
              color: colors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'جرّب كلمة أخرى أو تصفّح التصنيفات.',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
    ],
  );
}

class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    super.key,
    this.categories,
    required this.onTap,
    this.large = false,
  });
  final List<CategoryModel>? categories;
  final ValueChanged<CategoryModel?> onTap;
  final bool large;

  @override
  Widget build(BuildContext context) => GridView.count(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    crossAxisCount: 2,
    crossAxisSpacing: 12,
    mainAxisSpacing: 12,
    childAspectRatio: large ? .82 : .95,
    children: (categories ?? const <CategoryModel>[]).isEmpty
        ? const [
                CategoryCard(
                  name: 'Praline boxes',
                  image: 'assets/praline-box.png',
                  count: '12 products',
                ),
                CategoryCard(
                  name: 'Truffles',
                  image: 'assets/truffles.png',
                  count: '8 products',
                ),
                CategoryCard(
                  name: 'Dark bars',
                  image: 'assets/dark-bars.png',
                  count: '10 products',
                ),
                CategoryCard(
                  name: 'Gifts',
                  image: 'assets/gift-box.png',
                  count: '6 products',
                ),
              ]
              .map(
                (card) =>
                    GestureDetector(onTap: () => onTap(null), child: card),
              )
              .toList()
        : categories!
              .map(
                (category) => GestureDetector(
                  onTap: () => onTap(category),
                  child: CategoryCard(
                    name: category.name,
                    image: assetForImage(
                      category.image,
                      fallback: 'assets/dark-bars.png',
                    ),
                    count: 'Live catalog',
                  ),
                ),
              )
              .toList(),
  );
}

class CategoryCard extends StatelessWidget {
  const CategoryCard({
    super.key,
    required this.name,
    required this.image,
    required this.count,
  });
  final String name;
  final String image;
  final String count;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: Image.asset(image, fit: BoxFit.cover)),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Text(
            localCategoryName(context, name),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          child: Text(
            count == 'Live catalog'
                ? tr(context, count, 'الكتالوج المباشر')
                : count,
          ),
        ),
      ],
    ),
  );
}

class ProductGrid extends StatelessWidget {
  const ProductGrid({super.key, this.products, required this.onTap});
  final List<ProductModel>? products;
  final ValueChanged<ProductModel?> onTap;

  @override
  Widget build(BuildContext context) => Row(
    children: (products ?? const <ProductModel>[]).isEmpty
        ? [
            Expanded(
              child: ProductCard(
                title: '70% Dark Chocolate Bars',
                image: 'assets/chocolate-product-source.jpg',
                onTap: () => onTap(null),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ProductCard(
                title: 'Sea Salt Dark Chocolate',
                image: 'assets/dark-bars.png',
                onTap: () => onTap(null),
              ),
            ),
          ]
        : products!
              .take(2)
              .map(
                (product) => Expanded(
                  child: ProductCard(
                    title: product.title,
                    price: '${product.price} EGP',
                    image: assetForImage(
                      product.image,
                      fallback: 'assets/chocolate-product-source.jpg',
                    ),
                    onTap: () => onTap(product),
                  ),
                ),
              )
              .toList(),
  );
}

class ProductList extends StatelessWidget {
  const ProductList({
    super.key,
    required this.products,
    required this.onOpenProduct,
  });
  final List<ProductModel> products;
  final ValueChanged<ProductModel?> onOpenProduct;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const InfoCard(
        title: 'No products yet',
        subtitle: 'This category has no active products.',
      );
    }
    return Column(
      children: products
          .map(
            (product) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ProductCard(
                title: product.title,
                price: '${product.price} EGP',
                image: assetForImage(
                  product.image,
                  fallback: 'assets/chocolate-product-source.jpg',
                ),
                onTap: () => onOpenProduct(product),
              ),
            ),
          )
          .toList(),
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.title,
    required this.image,
    this.price = '415 EGP',
    required this.onTap,
  });
  final String title;
  final String image;
  final String price;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$title، $price',
    child: GestureDetector(
      onTap: onTap,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Image.asset(image, fit: BoxFit.cover),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
              child: Text(price),
            ),
          ],
        ),
      ),
    ),
  );
}

class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(subtitle),
        ],
      ),
    ),
  );
}

class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });
  final String title;
  final String subtitle;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: onTap,
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: Text(trailing ?? '›'),
    ),
  );
}

class SummaryRow extends StatelessWidget {
  const SummaryRow({
    super.key,
    required this.label,
    required this.value,
    this.strong = false,
  });
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(
      label,
      style: strong ? const TextStyle(fontWeight: FontWeight.w700) : null,
    ),
    trailing: Text(
      value,
      style: strong ? const TextStyle(fontWeight: FontWeight.w800) : null,
    ),
  );
}

class StepRow extends StatelessWidget {
  const StepRow({super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceAround,
    children: [
      Text(tr(context, '✓ Cart', '✓ السلة')),
      Text(tr(context, '● Review', '● المراجعة')),
      Text(tr(context, '○ Confirmation', '○ التأكيد')),
    ],
  );
}

class EmptyCart extends StatelessWidget {
  const EmptyCart({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 100),
      child: Column(
        children: [
          Icon(Icons.shopping_bag_outlined, size: 52),
          SizedBox(height: 12),
          Text(tr(context, 'Your cart is empty', 'السلة فارغة')),
          Text(
            tr(
              context,
              'Add your favorite chocolate products to complete your order.',
              'أضف منتجات الشوكولاتة المفضلة لإكمال طلبك.',
            ),
          ),
        ],
      ),
    );
  }
}

String assetForImage(String? image, {required String fallback}) {
  final value = image?.toLowerCase() ?? '';
  if (value.contains('praline')) return 'assets/praline-box.png';
  if (value.contains('truffle')) return 'assets/truffles.png';
  if (value.contains('gift')) return 'assets/gift-box.png';
  if (value.contains('bar') || value.contains('dark')) {
    return 'assets/dark-bars.png';
  }
  if (value.contains('chocolate')) return 'assets/chocolate-product-source.jpg';
  return fallback;
}
