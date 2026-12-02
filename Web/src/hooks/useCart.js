import { useCallback, useEffect, useState } from 'react';
import { loadCartItems, saveCartItems } from '../services/catalog';

export default function useCart() {
  const [cartItems, setCartItems] = useState(loadCartItems);

  const add = useCallback((productId = 'dark-70') => {
    setCartItems((items) => {
      const existing = items.find((item) => item.productId === productId);
      if (existing) {
        return items.map((item) => item.productId === productId ? { ...item, quantity: item.quantity + 1 } : item);
      }
      return [...items, { productId, quantity: 1 }];
    });
  }, []);

  const updateCartQuantity = useCallback((productId, delta) => {
    setCartItems((items) => items
      .map((item) => item.productId === productId ? { ...item, quantity: item.quantity + delta } : item)
      .filter((item) => item.quantity > 0));
  }, []);

  useEffect(() => saveCartItems(cartItems), [cartItems]);

  const cart = cartItems.reduce((sum, item) => sum + item.quantity, 0);

  return { cartItems, setCartItems, cart, add, addProduct: add, updateCartQuantity };
}
