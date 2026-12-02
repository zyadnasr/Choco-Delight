import { useCallback } from 'react';
import { createOrder, saveGuestOrder } from '../services/catalog';

export default function useCheckoutActions({
  token,
  address,
  cartItems,
  onGuestOrder,
  onOrderCreated,
  onCartCleared,
  onNavigate,
}) {
  const placeOrder = useCallback(async (couponCode) => {
    const order = await createOrder(token || null, address, cartItems, 'CASH_ON_DELIVERY', couponCode);
    if (!token) {
      saveGuestOrder(order);
      onGuestOrder(order);
    }
    onOrderCreated(order);
    onCartCleared();
    onNavigate('order-received');
  }, [token, address, cartItems, onGuestOrder, onOrderCreated, onCartCleared, onNavigate]);

  return { placeOrder };
}
