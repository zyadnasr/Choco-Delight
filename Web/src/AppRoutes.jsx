import Footer from './components/Footer';
import HeaderComponent from './components/Header';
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
import LoyaltyComponent from './components/account/Loyalty';
import OrderDetailsLocalizedComponent from './components/orders/OrderDetailsLocalized';
import OrdersLocalizedComponent from './components/orders/OrdersLocalized';
import OrderReceivedLocalizedComponent from './components/orders/OrderReceivedLocalized';
import AdminDashboardLocalizedComponent from './components/admin/AdminDashboardLocalized';

export default function AppRoutes({
  page, theme, rtl, dark, cart, navigate, authSession, copy, apiCatalog, apiCatalogError,
  selectedProductSlug, openProduct, add, searchQuery, addProduct, cartItems, checkoutConfig,
  checkoutConfigError, address, placeOrder, expireSession, saveAddressValue, guestOrder,
  selectedOrder, setSelectedOrder, editingAddress, setEditingAddress, notifications,
  changeTheme, changeLanguage, changeNotifications, apiMakers, apiMakersError,
  selectedMakerSlug, updateCartQuantity, login, register, logout,
}) {
  return <div className={theme + (rtl ? ' dir-rtl' : '') + ' page-' + page} dir={rtl ? 'rtl' : 'ltr'}>
    <div className="shell">
      {page !== 'admin' && <HeaderComponent dark={dark} rtl={rtl} cart={cart} currentPage={page} onTheme={changeTheme} onLanguage={changeLanguage} onSearch={(query) => navigate('search', { query })} onHome={() => navigate('home')} onCategories={() => navigate('categories')} onMakers={() => navigate('maker-collections')} onGifts={() => navigate('category-browser')} onAccount={() => navigate(authSession ? 'account' : 'sign-in-email')} onCart={() => navigate('cart')} onOrders={() => navigate('orders')} onSettings={() => navigate('settings')} onAdmin={() => navigate('admin')} />}
      <div key={page} className="route-view">
      {page === 'home' && <LiveHomeComponent copy={copy} apiCatalog={apiCatalog} catalogError={apiCatalogError} onProduct={openProduct} onCategories={() => navigate('categories')} onAccount={() => navigate(authSession ? 'account' : 'sign-in-email')} onCreateAccount={() => navigate('create-account')} />}
      {page === 'categories' && <LiveCategoriesComponent copy={copy} apiCatalog={apiCatalog} catalogError={apiCatalogError} onBack={() => navigate('home')} onProduct={() => navigate('category-products')} />}
      {page === 'product' && <ProductLiveComponent copy={copy} slug={selectedProductSlug} onBack={() => navigate('home')} onAdd={add} />}
      {page === 'search' && <SearchResultsComponent rtl={rtl} query={searchQuery} apiCatalog={apiCatalog} catalogError={apiCatalogError} onBack={() => navigate('home')} onProduct={openProduct} onAdd={addProduct} />}
      {page === 'cart' && <CartComponent rtl={rtl} apiCatalog={apiCatalog} checkoutConfig={checkoutConfig} items={cartItems} count={cart} onBack={() => navigate('home')} onCheckout={() => navigate('checkout')} onQuantityChange={updateCartQuantity} />}
      {page === 'checkout' && <CheckoutLiveComponent rtl={rtl} apiCatalog={apiCatalog} checkoutConfig={checkoutConfig} checkoutConfigError={checkoutConfigError} token={authSession?.token} address={address} items={cartItems} count={cart} onBack={() => navigate('cart')} onAddress={() => navigate('address')} onPayment={() => navigate('payment')} onSessionExpired={expireSession} onPlaceOrder={placeOrder} />}
      {page === 'address' && <AddressComponent rtl={rtl} value={address} onBack={() => navigate('checkout')} onSave={async (nextAddress) => { await saveAddressValue(nextAddress); navigate('checkout'); }} />}
      {page === 'payment' && <PaymentComponent rtl={rtl} checkoutConfig={checkoutConfig} checkoutConfigError={checkoutConfigError} onBack={() => navigate('checkout')} />}
      {page === 'category-browser' && <CategoryBrowserComponent apiCatalog={apiCatalog} catalogError={apiCatalogError} onBack={() => navigate('home')} onProducts={() => navigate('category-products')} />}
      {page === 'category-products' && <LiveCategoryProductsComponent rtl={rtl} apiCatalog={apiCatalog} catalogError={apiCatalogError} onBack={() => navigate('categories')} onProduct={openProduct} onAdd={addProduct} />}
      {page === 'sign-in-email' && <SignInEmailComponent rtl={rtl} onBack={() => navigate('home')} onCreate={() => navigate('create-account')} onLogin={async (email, password) => { await login(email, password); navigate('account'); }} />}
      {page === 'sign-in-phone' && <SignInPhoneComponent rtl={rtl} onBack={() => navigate('home')} onEmail={() => navigate('sign-in-email')} />}
      {page === 'create-account' && <CreateAccountComponent rtl={rtl} onBack={() => navigate('sign-in-email')} onRegister={async (name, email, password) => { await register(name, email, password); navigate('account'); }} />}
      {page === 'orders' && <OrdersLocalizedComponent rtl={rtl} token={authSession?.token} guestOrder={guestOrder} onSessionExpired={expireSession} onBack={() => navigate('home')} onDetails={(order) => { setSelectedOrder(order); navigate('order-details', { orderId: order.orderNo || order.id }); }} />}
      {page === 'order-details' && <OrderDetailsLocalizedComponent rtl={rtl} order={selectedOrder} onBack={() => navigate('orders')} />}
      {page === 'account' && <AccountLiveComponent rtl={rtl} user={authSession?.user} onBack={() => navigate('home')} onOrders={() => navigate('orders')} onAddresses={() => { setEditingAddress(null); navigate('addresses'); }} onSettings={() => navigate('settings')} onLogout={logout} />}
      {page === 'addresses' && <AddressesLocalizedComponent rtl={rtl} token={authSession?.token} onSessionExpired={expireSession} onBack={() => navigate('account')} onAdd={() => { setEditingAddress(null); navigate('address-manager'); }} onEdit={(savedAddress) => { setEditingAddress(savedAddress); navigate('address-manager'); }} />}
      {page === 'address-manager' && <SavedAddressFormComponent rtl={rtl} token={authSession?.token} initialAddress={editingAddress} onSessionExpired={expireSession} onBack={() => navigate('addresses')} onSaved={() => navigate('addresses')} />}
      {page === 'settings' && <SettingsLocalizedComponent rtl={rtl} dark={dark} notifications={notifications} onTheme={changeTheme} onLanguage={changeLanguage} onNotifications={changeNotifications} onBack={() => navigate('account')} onHelp={() => navigate('help')} onContact={() => navigate('contact')} />}{page === 'help' && <SupportPage rtl={rtl} type="help" onBack={() => navigate('settings')} />}{page === 'contact' && <SupportPage rtl={rtl} type="contact" onBack={() => navigate('settings')} />}
      {page === 'loyalty' && <LoyaltyComponent rtl={rtl} token={authSession?.token} onSessionExpired={expireSession} onBack={() => navigate('home')} />}
      {page === 'maker-collections' && <MakerCollectionsComponent rtl={rtl} makers={apiMakers} makersError={apiMakersError} onBack={() => navigate('home')} onDetails={(slug) => { setSelectedMakerSlug(slug); navigate('maker-details'); }} />}
      {page === 'maker-details' && <MakerDetailsComponent rtl={rtl} makerSlug={selectedMakerSlug} makersError={apiMakersError} onBack={() => navigate('maker-collections')} onProduct={openProduct} />}
      {page === 'order-received' && <OrderReceivedLocalizedComponent rtl={rtl} order={selectedOrder} onHome={() => navigate('home')} onOrders={() => { if (selectedOrder) setSelectedOrder(selectedOrder); navigate('orders'); }} />}
      {page === 'admin' && <AdminDashboardLocalizedComponent rtl={rtl} token={authSession?.token} onSessionExpired={expireSession} onSignIn={() => navigate('sign-in-email')} onBack={() => navigate('home')} />}
      </div>
      {page !== 'admin' && <Footer page={page} rtl={rtl} onNavigate={navigate} />}
    </div>
  </div>;
}
