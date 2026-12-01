import React, { useCallback, useEffect, useMemo, useState } from 'react';
import { createRoot } from 'react-dom/client';
import './styles.css';
import BrandLogo from './components/BrandLogo';
import Footer from './components/Footer';
import PageTitle from './components/PageTitle';
import SupportPage from './components/SupportPage';
import CartComponent from './components/shop/Cart';
import CheckoutLiveComponent from './components/shop/CheckoutLive';
import ProductLiveComponent from './components/shop/ProductLive';
import SearchResultsComponent from './components/shop/SearchResults';
import CategoryBrowserComponent from './components/shop/CategoryBrowser';
import LiveCategoriesComponent from './components/shop/LiveCategories';
import LiveCategoryProductsComponent from './components/shop/LiveCategoryProducts';
import LiveHomeComponent from './components/shop/LiveHome';
import MakerCollectionsComponent from './components/shop/MakerCollections';
import MakerDetailsComponent from './components/shop/MakerDetails';
import AddressComponent from './components/address/Address';
import PaymentComponent from './components/checkout/Payment';
import CreateAccountComponent from './components/auth/CreateAccount';
import SignInEmailComponent from './components/auth/SignInEmail';
import SignInPhoneComponent from './components/auth/SignInPhone';
import AccountLiveComponent from './components/account/AccountLive';
import AddressesLocalizedComponent from './components/account/AddressesLocalized';
import SavedAddressFormComponent from './components/account/SavedAddressForm';
import SettingsLocalizedComponent from './components/account/SettingsLocalized';
import OrderDetailsLocalizedComponent from './components/orders/OrderDetailsLocalized';
import OrdersLocalizedComponent from './components/orders/OrdersLocalized';
import OrderReceivedLocalizedComponent from './components/orders/OrderReceivedLocalized';
import AdminDashboardLocalizedComponent from './components/admin/AdminDashboardLocalized';
import { clearAuthSession, createOrder, fetchAddresses, fetchCatalog, fetchCheckoutConfig, fetchLoyalty, fetchMakers, fetchPreferences, isAuthTokenExpired, loadAuthSession, loadCartItems, loadGuestOrder, loginUser, registerUser, saveAddress, saveAuthSession, saveCartItems, saveGuestOrder, updatePreferences } from './services/catalog';

const A = '/assets/';
const arCopy = { eyebrow: 'حلاوة صغيرة، توصلك لحد عندك', heroTitle: 'إيه نفسك فيه النهارده؟', heroCopy: 'شوكولاتة مصنوعة على دفعات صغيرة، هدايا مختارة، وحلاوة يومية للمشاركة.', browse: 'تصفح التصنيفات', best: 'اكتشف الأكثر مبيعًا ↗', categoryTitle: 'بتدور على أي تصنيف؟', viewAll: 'عرض الكل ↗', products: 'منتجات', customers: 'عميل', satisfaction: 'نسبة الرضا', offers: 'عروض الصانع', pending: 'في انتظار موافقة المالك', minimum: 'الحد الأدنى للطلب قيد المراجعة.', sales: 'الأكثر مبيعًا' };

const routePaths = {
  home: '/', categories: '/categories', 'category-products': '/categories/products', 'category-browser': '/gifts',
  product: '/products', search: '/search', cart: '/cart', checkout: '/checkout', address: '/checkout/address', payment: '/checkout/payment',
  'sign-in-email': '/sign-in', 'sign-in-phone': '/sign-in/phone', 'create-account': '/create-account', orders: '/orders',
  'order-details': '/orders/details', account: '/account', addresses: '/account/addresses', 'address-manager': '/account/addresses/edit', settings: '/settings', loyalty: '/loyalty',
  'maker-collections': '/makers', 'maker-details': '/makers/details', 'order-received': '/order-received', help: '/help', contact: '/contact', admin: '/admin',
}; 

function routeFromLocation() {
  const path = window.location.pathname.replace(/\/+$/, '') || '/';
  if (path === '/') return { page: 'home' };
  if (path.startsWith('/products/')) return { page: 'product', slug: decodeURIComponent(path.slice('/products/'.length)) || 'dark-70' };
  if (path.startsWith('/orders/') && path !== '/orders/details') return { page: 'order-details' };
  const match = Object.entries(routePaths).find(([, route]) => route === path);
  return match ? { page: match[0] } : { page: 'home' };
}

function pathForPage(page, options = {}) {
  if (page === 'product') return `${routePaths.product}/${encodeURIComponent(options.slug || 'dark-70')}`;
  if (page === 'order-details' && options.orderId) return `${routePaths.orders}/${encodeURIComponent(options.orderId)}`;
  return routePaths[page] || routePaths.home;
}

function App() {
  const [dark, setDark] = useState(() => window.localStorage.getItem('choco-delight-theme-v1') === 'dark');
  const [rtl, setRtl] = useState(() => window.localStorage.getItem('choco-delight-language-v1') === 'ar');
  const initialRoute = useMemo(routeFromLocation, []);
  const [page, setPage] = useState(initialRoute.page);
  const [selectedOrder, setSelectedOrder] = useState(null);
  const [guestOrder, setGuestOrder] = useState(loadGuestOrder);
  const [selectedProductSlug, setSelectedProductSlug] = useState(initialRoute.slug || 'dark-70');
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedMakerSlug, setSelectedMakerSlug] = useState('choco-delight');
  const [cartItems, setCartItems] = useState(loadCartItems);
  const [apiCatalog, setApiCatalog] = useState(null);
  const [apiCatalogError, setApiCatalogError] = useState('');
  const [apiMakers, setApiMakers] = useState(null);
  const [apiMakersError, setApiMakersError] = useState('');
  const [authSession, setAuthSession] = useState(loadAuthSession);
  const [notifications, setNotifications] = useState(true);
  const [checkoutConfig, setCheckoutConfig] = useState(null);
  const [checkoutConfigError, setCheckoutConfigError] = useState('');
  const [address, setAddress] = useState(() => window.localStorage.getItem('choco-delight-address-v1') || '');
  const [editingAddress, setEditingAddress] = useState(null);
  const [showSplash, setShowSplash] = useState(true);
  const theme = useMemo(() => dark ? 'theme-dark' : 'theme-light', [dark]);
  const copy = rtl ? arCopy : null;
  const cart = cartItems.reduce((sum, item) => sum + item.quantity, 0);
  const navigate = useCallback((nextPage, options = {}, replace = false) => {
    const nextPath = pathForPage(nextPage, options);
    if (window.location.pathname !== nextPath) {
      window.history[replace ? 'replaceState' : 'pushState']({}, '', nextPath);
    }
    if (options.slug) setSelectedProductSlug(options.slug);
    if (options.query !== undefined) setSearchQuery(options.query);
    setPage(nextPage);
  }, []);
  const openProduct = (slug = 'dark-70') => navigate('product', { slug });
  const expireSession = () => { clearAuthSession(); setAuthSession(null); navigate('sign-in-email'); };
  const syncPreferences = (next) => { if (authSession?.token) updatePreferences(authSession.token, next).catch((error) => { if (error.status === 401) expireSession(); }); };
  const changeTheme = (nextDark) => { setDark(nextDark); syncPreferences({ theme: nextDark ? 'dark' : 'light' }); };
  const changeLanguage = (nextRtl) => { setRtl(nextRtl); syncPreferences({ language: nextRtl ? 'ar' : 'en' }); };
  const changeNotifications = (nextValue) => { setNotifications(nextValue); syncPreferences({ notifications: nextValue }); };
  const add = (productId = 'dark-70') => setCartItems((items) => { const existing = items.find((item) => item.productId === productId); if (existing) return items.map((item) => item.productId === productId ? { ...item, quantity: item.quantity + 1 } : item); return [...items, { productId, quantity: 1 }]; });
  const addProduct = (productId) => setCartItems((items) => { const existing = items.find((item) => item.productId === productId); if (existing) return items.map((item) => item.productId === productId ? { ...item, quantity: item.quantity + 1 } : item); return [...items, { productId, quantity: 1 }]; });
  const updateCartQuantity = (productId, delta) => setCartItems((items) => items.map((item) => item.productId === productId ? { ...item, quantity: item.quantity + delta } : item).filter((item) => item.quantity > 0));
  useEffect(() => saveCartItems(cartItems), [cartItems]);
  useEffect(() => window.localStorage.setItem('choco-delight-theme-v1', dark ? 'dark' : 'light'), [dark]);
  useEffect(() => window.localStorage.setItem('choco-delight-language-v1', rtl ? 'ar' : 'en'), [rtl]);
  useEffect(() => window.localStorage.setItem('choco-delight-address-v1', address), [address]);
  useEffect(() => { fetchCatalog().then((data) => { setApiCatalog(data); setApiCatalogError(''); }).catch((error) => setApiCatalogError(error.message)); }, []);
  useEffect(() => { fetchMakers().then((data) => { setApiMakers(data); setApiMakersError(''); }).catch((error) => setApiMakersError(error.message)); }, []);
  useEffect(() => { fetchCheckoutConfig().then((data) => { setCheckoutConfig(data); setCheckoutConfigError(''); }).catch((error) => setCheckoutConfigError(error.message)); }, []);
  useEffect(() => { const input = document.querySelector('.header-search input'); if (!input) return undefined; const submitSearch = (event) => { if (event.key !== 'Enter') return; event.preventDefault(); const query = input.value.trim(); if (query) navigate('search', { query }); }; input.addEventListener('keydown', submitSearch); return () => input.removeEventListener('keydown', submitSearch); }, [page, navigate]);
  useEffect(() => { if (!authSession?.token) return undefined; fetchPreferences(authSession.token).then((preferences) => { setDark(preferences.theme === 'dark'); setRtl(preferences.language === 'ar'); setNotifications(preferences.notifications); }).catch((error) => { if (error.status === 401) expireSession(); }); return undefined; }, [authSession?.token]);
  useEffect(() => { if (!authSession?.token) return undefined; fetchAddresses(authSession.token).then((addresses) => { const saved = addresses[0]; if (saved) setAddress([saved.city, saved.street, saved.building, saved.details].filter(Boolean).join(', ')); }).catch((error) => { if (error.status === 401) expireSession(); }); return undefined; }, [authSession?.token]);
  useEffect(() => {
    const handlePopState = () => {
      const nextRoute = routeFromLocation();
      if (nextRoute.slug) setSelectedProductSlug(nextRoute.slug);
      setPage(nextRoute.page);
    };
    window.addEventListener('popstate', handlePopState);
    return () => window.removeEventListener('popstate', handlePopState);
  }, []);
  useEffect(() => { if (!authSession?.token) return undefined; const checkSession = () => { if (isAuthTokenExpired(authSession.token)) expireSession(); }; checkSession(); const interval = window.setInterval(checkSession, 30_000); window.addEventListener('focus', checkSession); return () => { window.clearInterval(interval); window.removeEventListener('focus', checkSession); }; }, [authSession?.token]);
  useEffect(() => { window.scrollTo({ top: 0, behavior: 'smooth' }); }, [page]);
  useEffect(() => {
    const timer = window.setTimeout(() => setShowSplash(false), 1200);
    return () => window.clearTimeout(timer);
  }, []);
  if (showSplash) return <Splash />;
  return <div className={`${theme}${rtl ? ' dir-rtl' : ''} page-${page}`} dir={rtl ? 'rtl' : 'ltr'}>
    <div className="shell">
      {page !== 'admin' && <Header dark={dark} rtl={rtl} cart={cart} currentPage={page} onTheme={changeTheme} onLanguage={changeLanguage} onSearch={(query) => navigate('search', { query })} onHome={() => navigate('home')} onCategories={() => navigate('categories')} onMakers={() => navigate('maker-collections')} onGifts={() => navigate('category-browser')} onAccount={() => navigate(authSession ? 'account' : 'sign-in-email')} onCart={() => navigate('cart')} onOrders={() => navigate('orders')} onSettings={() => navigate('settings')} onAdmin={() => navigate('admin')} />}
      <div key={page} className="route-view">
      {page === 'home' && <LiveHomeComponent copy={copy} apiCatalog={apiCatalog} catalogError={apiCatalogError} onProduct={openProduct} onCategories={() => navigate('categories')} onAccount={() => navigate(authSession ? 'account' : 'sign-in-email')} onCreateAccount={() => navigate('create-account')} />}
      {page === 'categories' && <LiveCategoriesComponent copy={copy} apiCatalog={apiCatalog} catalogError={apiCatalogError} onBack={() => navigate('home')} onProduct={() => navigate('category-products')} />}
      {page === 'product' && <ProductLiveComponent copy={copy} slug={selectedProductSlug} onBack={() => navigate('home')} onAdd={add} />}
      {page === 'search' && <SearchResultsComponent rtl={rtl} query={searchQuery} apiCatalog={apiCatalog} catalogError={apiCatalogError} onBack={() => navigate('home')} onProduct={openProduct} onAdd={addProduct} />}
      {page === 'cart' && <CartComponent rtl={rtl} apiCatalog={apiCatalog} checkoutConfig={checkoutConfig} items={cartItems} count={cart} onBack={() => navigate('home')} onCheckout={() => navigate('checkout')} onQuantityChange={updateCartQuantity} />}
      {page === 'checkout' && <CheckoutLiveComponent rtl={rtl} apiCatalog={apiCatalog} checkoutConfig={checkoutConfig} checkoutConfigError={checkoutConfigError} token={authSession?.token} address={address} items={cartItems} count={cart} onBack={() => navigate('cart')} onAddress={() => navigate('address')} onPayment={() => navigate('payment')} onSessionExpired={expireSession} onPlaceOrder={async (couponCode) => { const order = await createOrder(authSession?.token || null, address, cartItems, 'CASH_ON_DELIVERY', couponCode); if (!authSession?.token) { saveGuestOrder(order); setGuestOrder(order); } setSelectedOrder(order); setCartItems([]); navigate('order-received'); }} />}
      {page === 'address' && <AddressComponent rtl={rtl} value={address} onBack={() => navigate('checkout')} onSave={async (nextAddress) => { if (authSession?.token) { const saved = await saveAddress(authSession.token, nextAddress.label, nextAddress); setAddress([saved.city, saved.street, saved.building, saved.details].filter(Boolean).join(', ')); } else { setAddress([nextAddress.city, nextAddress.street, nextAddress.building, nextAddress.details].filter(Boolean).join(', ')); } navigate('checkout'); }} />}
      {page === 'payment' && <PaymentComponent rtl={rtl} checkoutConfig={checkoutConfig} checkoutConfigError={checkoutConfigError} onBack={() => navigate('checkout')} />}
      {page === 'category-browser' && <CategoryBrowserComponent apiCatalog={apiCatalog} catalogError={apiCatalogError} onBack={() => navigate('home')} onProducts={() => navigate('category-products')} />}
      {page === 'category-products' && <LiveCategoryProductsComponent rtl={rtl} apiCatalog={apiCatalog} catalogError={apiCatalogError} onBack={() => navigate('categories')} onProduct={openProduct} onAdd={addProduct} />}
      {page === 'sign-in-email' && <SignInEmailComponent rtl={rtl} onBack={() => navigate('home')} onCreate={() => navigate('create-account')} onLogin={async (email, password) => { const data = await loginUser(email, password); saveAuthSession(data); setAuthSession(data); navigate('account'); }} />}
      {page === 'sign-in-phone' && <SignInPhoneComponent rtl={rtl} onBack={() => navigate('home')} onEmail={() => navigate('sign-in-email')} />}
      {page === 'create-account' && <CreateAccountComponent rtl={rtl} onBack={() => navigate('sign-in-email')} onRegister={async (name, email, password) => { const data = await registerUser(name, email, password); saveAuthSession(data); setAuthSession(data); navigate('account'); }} />}
      {page === 'orders' && <OrdersLocalizedComponent rtl={rtl} token={authSession?.token} guestOrder={guestOrder} onSessionExpired={expireSession} onBack={() => navigate('home')} onDetails={(order) => { setSelectedOrder(order); navigate('order-details', { orderId: order.orderNo || order.id }); }} />}
      {page === 'order-details' && <OrderDetailsLocalizedComponent rtl={rtl} order={selectedOrder} onBack={() => navigate('orders')} />}
      {page === 'account' && <AccountLiveComponent rtl={rtl} user={authSession?.user} onBack={() => navigate('home')} onOrders={() => navigate('orders')} onAddresses={() => { setEditingAddress(null); navigate('addresses'); }} onSettings={() => navigate('settings')} onLogout={() => { clearAuthSession(); setAuthSession(null); navigate('home'); }} />}
      {page === 'addresses' && <AddressesLocalizedComponent rtl={rtl} token={authSession?.token} onSessionExpired={expireSession} onBack={() => navigate('account')} onAdd={() => { setEditingAddress(null); navigate('address-manager'); }} onEdit={(savedAddress) => { setEditingAddress(savedAddress); navigate('address-manager'); }} />}
      {page === 'address-manager' && <SavedAddressFormComponent rtl={rtl} token={authSession?.token} initialAddress={editingAddress} onSessionExpired={expireSession} onBack={() => navigate('addresses')} onSaved={() => navigate('addresses')} />}
      {page === 'settings' && <SettingsLocalizedComponent rtl={rtl} dark={dark} notifications={notifications} onTheme={changeTheme} onLanguage={changeLanguage} onNotifications={changeNotifications} onBack={() => navigate('account')} onHelp={() => navigate('help')} onContact={() => navigate('contact')} />}{page === 'help' && <SupportPage rtl={rtl} type="help" onBack={() => navigate('settings')} />}{page === 'contact' && <SupportPage rtl={rtl} type="contact" onBack={() => navigate('settings')} />}
      {page === 'loyalty' && <Loyalty rtl={rtl} token={authSession?.token} onSessionExpired={expireSession} onBack={() => navigate('home')} />}
      {page === 'maker-collections' && <MakerCollectionsComponent rtl={rtl} makers={apiMakers} makersError={apiMakersError} onBack={() => navigate('home')} onDetails={(slug) => { setSelectedMakerSlug(slug); navigate('maker-details'); }} />}
      {page === 'maker-details' && <MakerDetailsComponent rtl={rtl} makerSlug={selectedMakerSlug} makersError={apiMakersError} onBack={() => navigate('maker-collections')} onProduct={openProduct} />}
      {page === 'order-received' && <OrderReceivedLocalizedComponent rtl={rtl} order={selectedOrder} onHome={() => navigate('home')} onOrders={() => { if (selectedOrder) setSelectedOrder(selectedOrder); navigate('orders'); }} />}
      {page === 'admin' && <AdminDashboardLocalizedComponent rtl={rtl} token={authSession?.token} onSessionExpired={expireSession} onSignIn={() => navigate('sign-in-email')} onBack={() => navigate('home')} />}
      </div>
      {page !== 'admin' && <Footer page={page} rtl={rtl} onNavigate={navigate} />}
    </div>
  </div>;
}

function Splash() {
  return <main className="splash-screen" aria-label="Choco Delight loading">
    <div className="splash-lockup">
      <BrandLogo dark large />
      <div className="splash-divider" aria-hidden="true" />
      <span className="splash-tagline">Wholesale chocolate marketplace for retailers</span>
    </div>
  </main>;
}

function Header({ dark, rtl, cart, currentPage, onTheme, onLanguage, onSearch, onHome, onCategories, onMakers, onGifts, onAccount, onCart, onOrders, onSettings, onAdmin }) {
  const [preferencesOpen, setPreferencesOpen] = useState(false);
  const labels = rtl ? { home: 'الرئيسية', categories: 'التصنيفات', makers: 'الصنّاع', gifts: 'هدايا', search: 'ابحث عن شوكولاتة أو صانع...', account: 'حسابي', cart: 'السلة', preferences: 'التفضيلات', subtitle: 'تخصيص مساحة العمل والروابط السريعة', language: 'اللغة', appearance: 'المظهر', navigation: 'التنقل', quickAccess: 'وصول سريع', orders: 'الطلبات', settings: 'الإعدادات', admin: 'لوحة الإدارة', ordersDescription: 'تتبع الشحنات وسجل العملاء', settingsDescription: 'أمان الحساب والفواتير والتنبيهات', adminDescription: 'التحليلات والصلاحيات والمخزون', active: 'نشط', pro: 'احترافي', english: 'English', arabic: 'العربية', light: 'فاتح', dark: 'داكن' } : { home: 'Home', categories: 'Categories', makers: 'Makers', gifts: 'Gifts', search: 'Search chocolate or makers...', account: 'My account', cart: 'Cart', preferences: 'Preferences', subtitle: 'Customize workspace & quick links', language: 'Language', appearance: 'Appearance', navigation: 'Navigation', quickAccess: 'Quick Access', orders: 'Orders', settings: 'Settings', admin: 'Admin dashboard', ordersDescription: 'Track shipments & customer history', settingsDescription: 'Account security, billing & alerts', adminDescription: 'Analytics, team roles & inventory', active: '3 active', pro: 'Pro', english: 'English', arabic: 'العربية', light: 'Light', dark: 'Dark' };
  const isActive = (target) => target === 'home' ? currentPage === 'home' : target === 'categories' ? ['categories', 'category-products'].includes(currentPage) : target === 'makers' ? ['maker-collections', 'maker-details'].includes(currentPage) : currentPage === 'category-browser';
  const closeAfter = (handler) => () => { handler(); setPreferencesOpen(false); };
  return <header className="header"><button className="brand" onClick={onHome}><BrandLogo dark={dark} /><small className="brand-subtitle">{rtl ? 'سوق الشوكولاتة بالجملة' : 'Wholesale chocolate marketplace'}</small></button><nav className="site-nav"><a className={isActive('home') ? 'active' : ''} onClick={onHome}>{labels.home}</a><a className={isActive('categories') ? 'active' : ''} onClick={onCategories}>{labels.categories}</a><a className={isActive('makers') ? 'active' : ''} onClick={onMakers}>{labels.makers}</a><a className={isActive('gifts') ? 'active' : ''} onClick={onGifts}>{labels.gifts}</a></nav><label className="header-search"><span>⌕</span><input aria-label={labels.search} placeholder={labels.search} /></label><div className="header-actions"><button className="header-account" onClick={onAccount}>{labels.account}</button><button className="header-cart" aria-label={`${labels.cart}${cart ? ` (${cart})` : ''}`} onClick={onCart}>{labels.cart}{cart > 0 && <span className="cart-count-badge">{cart}</span>}</button><div className="preferences-wrap"><button className="header-preferences" aria-label={labels.preferences} aria-expanded={preferencesOpen} onClick={() => setPreferencesOpen((open) => !open)}>⚙</button>{preferencesOpen && <div className="preferences-menu redesigned-preferences" role="dialog" aria-label={labels.preferences}><div className="preferences-head"><div className="preferences-heading"><span className="preferences-icon">⚙</span><div><b>{labels.preferences}</b><small>{labels.subtitle}</small></div></div><button className="preferences-close" aria-label="Close preferences" onClick={() => setPreferencesOpen(false)}>×</button></div><div className="preferences-controls"><div className="preferences-control"><span>{labels.language}</span><div className="segmented-control"><button className={!rtl ? 'selected' : ''} onClick={closeAfter(() => onLanguage(false))}>{labels.english}</button><button className={rtl ? 'selected' : ''} onClick={closeAfter(() => onLanguage(true))}>{labels.arabic}</button></div></div><div className="preferences-control"><span>{labels.appearance}</span><div className="segmented-control"><button className={!dark ? 'selected' : ''} onClick={closeAfter(() => onTheme(false))}><i>☼</i>{labels.light}</button><button className={dark ? 'selected' : ''} onClick={closeAfter(() => onTheme(true))}><i>☾</i>{labels.dark}</button></div></div></div><div className="preferences-nav-heading"><span>{labels.navigation}</span><small>{labels.quickAccess}</small></div><div className="preferences-links"><button className="nav-card active" onClick={closeAfter(onOrders)}><span className="nav-card-icon">♧</span><span className="nav-card-copy"><b>{labels.orders}</b><small>{labels.ordersDescription}</small></span><em>{labels.active}</em><strong>›</strong></button><button className="nav-card" onClick={closeAfter(onSettings)}><span className="nav-card-icon">⚙</span><span className="nav-card-copy"><b>{labels.settings}</b><small>{labels.settingsDescription}</small></span><strong>›</strong></button><button className="nav-card" onClick={closeAfter(onAdmin)}><span className="nav-card-icon">⊞</span><span className="nav-card-copy"><b>{labels.admin}</b><small>{labels.adminDescription}</small></span><em className="nav-card-pro">{labels.pro}</em><strong>›</strong></button></div></div>}</div></div></header>;
}
function Loyalty({ rtl, token, onSessionExpired, onBack }) { const t = rtl ? { title: 'الولاء', eyebrow: 'مكافآت Choco Delight', points: 'نقطة', next: 'نقطة حتى مكافأتك القادمة', progress: 'التقدم نحو المكافأة التالية', how: 'كيف تعمل؟', point: 'نقطة واحدة', per: 'لكل ١٠ جنيه', delivery: 'توصيل مجاني', deliveryNote: 'على طلبات المكافآت', offers: 'عروض الأعضاء', history: 'ملخص المكافآت', earned: 'النقاط المكتسبة من الطلبات', reward: 'المكافأة القادمة', active: 'قيد التقدم', login: 'سجل الدخول لعرض نقاطك', loading: 'جارٍ تحميل المكافآت...' } : { title: 'Loyalty', eyebrow: 'Choco Delight rewards', points: 'points', next: 'points until your next reward', progress: 'Progress to your next reward', how: 'How it works', point: '1 point', per: 'for every 10 EGP', delivery: 'Free delivery', deliveryNote: 'on reward orders', offers: 'Member offers', history: 'Rewards summary', earned: 'Points earned from orders', reward: 'Next reward', active: 'In progress', login: 'Sign in to view your points', loading: 'Loading your rewards...' }; const [loyalty, setLoyalty] = useState(null); const [error, setError] = useState(''); useEffect(() => { if (!token) return; fetchLoyalty(token).then(setLoyalty).catch((err) => { if (err.status === 401) { onSessionExpired(); return; } setError(err.message); }); }, [token, onSessionExpired]); const points = loyalty?.points || 0; const target = loyalty?.target || 1; const remaining = Math.max(target - points, 0); const progress = Math.min((points / target) * 100, 100); return <main className="page loyalty-page"><PageTitle title={t.title} onBack={onBack} />{!token && <p className="muted">{t.login}</p>}{token && !loyalty && !error && <p className="muted">{t.loading}</p>}{error && <p className="error-text" role="alert">{error}</p>}{token && loyalty && <><section className="loyalty-card"><p className="eyebrow">{t.eyebrow}</p><h1>{points.toLocaleString()} {t.points}</h1><p>{remaining.toLocaleString()} {t.next}</p><div className="loyalty-progress-label"><span>{t.progress}</span><b>{points.toLocaleString()} / {target.toLocaleString()}</b></div><div className="progress" role="progressbar" aria-valuenow={points} aria-valuemin="0" aria-valuemax={target} style={{ '--loyalty-progress': `${progress}%` }}><span /></div></section><section className="loyalty-summary"><h2>{t.history}</h2><div className="loyalty-summary-grid"><div><small>{t.earned}</small><b>{points.toLocaleString()}</b><span>{t.active}</span></div><div><small>{t.reward}</small><b>{loyalty.rewardLabel}</b><span>{remaining.toLocaleString()} {t.next}</span></div></div></section></>}{<section className="loyalty-how"><h2>{t.how}</h2><div className="benefit-grid"><div><span className="benefit-icon">✦</span><b>{t.point}</b><small>{t.per}</small></div><div><span className="benefit-icon">⌖</span><b>{loyalty?.freeDeliveryEnabled ? t.delivery : (rtl ? 'التوصيل القياسي' : 'Standard delivery')}</b><small>{t.deliveryNote}</small></div><div><span className="benefit-icon">♢</span><b>{t.offers}</b><small>{loyalty?.memberOffersLabel || ''}</small></div></div></section>}</main>; }
createRoot(document.getElementById('root')).render(<App />);
