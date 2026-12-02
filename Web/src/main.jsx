import React, { useCallback, useMemo } from 'react';
import { createRoot } from 'react-dom/client';
import './styles.css';
import SplashScreen from './components/Splash';
import useCart from './hooks/useCart';
import useCatalogData from './hooks/useCatalogData';
import usePreferences from './hooks/usePreferences';
import useAuthSession from './hooks/useAuthSession';
import useAddress from './hooks/useAddress';
import useCheckoutActions from './hooks/useCheckoutActions';
import useNavigation from './hooks/useNavigation';
import useAppState from './hooks/useAppState';
import AppRoutes from './AppRoutes';

const arCopy = { eyebrow: 'حلاوة صغيرة، توصلك لحد عندك', heroTitle: 'إيه نفسك فيه النهارده؟', heroCopy: 'شوكولاتة مصنوعة على دفعات صغيرة، هدايا مختارة، وحلاوة يومية للمشاركة.', browse: 'تصفح التصنيفات', best: 'اكتشف الأكثر مبيعًا ↗', categoryTitle: 'بتدور على أي تصنيف؟', viewAll: 'عرض الكل ↗', products: 'منتجات', customers: 'عميل', satisfaction: 'نسبة الرضا', offers: 'عروض الصانع', pending: 'في انتظار موافقة المالك', minimum: 'الحد الأدنى للطلب قيد المراجعة.', sales: 'الأكثر مبيعًا' };
function App() {
  const { page, selectedProductSlug, searchQuery, navigate, openProduct } = useNavigation();
  const { selectedOrder, setSelectedOrder, guestOrder, setGuestOrder, selectedMakerSlug, showSplash } = useAppState();
  const { cartItems, setCartItems, cart, add, addProduct, updateCartQuantity } = useCart();
  const { apiCatalog, apiCatalogError, apiMakers, apiMakersError, checkoutConfig, checkoutConfigError } = useCatalogData();
  const { authSession: currentAuthSession, expireSession, login, register, logout } = useAuthSession({ navigate });
  const authSession = currentAuthSession;
  const { address, setAddress, editingAddress, setEditingAddress, saveAddressValue } = useAddress({ token: authSession?.token, onSessionExpired: expireSession });
  const clearCart = useCallback(() => setCartItems([]), []);
  const { placeOrder } = useCheckoutActions({ token: authSession?.token, address, cartItems, onGuestOrder: setGuestOrder, onOrderCreated: setSelectedOrder, onCartCleared: clearCart, onNavigate: navigate });
  const { dark, rtl, notifications, changeTheme, changeLanguage, changeNotifications } = usePreferences({ token: authSession?.token, onSessionExpired: expireSession });
  const theme = useMemo(() => dark ? 'theme-dark' : 'theme-light', [dark]);
  const copy = rtl ? arCopy : null;
  if (showSplash) return <SplashScreen />;
  return <AppRoutes
    page={page}
    theme={theme}
    rtl={rtl}
    dark={dark}
    cart={cart}
    navigate={navigate}
    authSession={authSession}
    copy={copy}
    apiCatalog={apiCatalog}
    apiCatalogError={apiCatalogError}
    selectedProductSlug={selectedProductSlug}
    openProduct={openProduct}
    add={add}
    searchQuery={searchQuery}
    addProduct={addProduct}
    cartItems={cartItems}
    checkoutConfig={checkoutConfig}
    checkoutConfigError={checkoutConfigError}
    address={address}
    placeOrder={placeOrder}
    expireSession={expireSession}
    saveAddressValue={saveAddressValue}
    guestOrder={guestOrder}
    selectedOrder={selectedOrder}
    setSelectedOrder={setSelectedOrder}
    editingAddress={editingAddress}
    setEditingAddress={setEditingAddress}
    notifications={notifications}
    changeTheme={changeTheme}
    changeLanguage={changeLanguage}
    changeNotifications={changeNotifications}
    apiMakers={apiMakers}
    apiMakersError={apiMakersError}
    selectedMakerSlug={selectedMakerSlug}
    updateCartQuantity={updateCartQuantity}
    login={login}
    register={register}
    logout={logout}
  />;
}

createRoot(document.getElementById('root')).render(<App />);
