import { useEffect, useState } from 'react';
import { loadGuestOrder } from '../services/catalog';

export default function useAppState() {
  const [selectedOrder, setSelectedOrder] = useState(null);
  const [guestOrder, setGuestOrder] = useState(loadGuestOrder);
  const [selectedMakerSlug, setSelectedMakerSlug] = useState('choco-delight');
  const [showSplash, setShowSplash] = useState(true);

  useEffect(() => {
    const timer = window.setTimeout(() => setShowSplash(false), 1200);
    return () => window.clearTimeout(timer);
  }, []);

  return {
    selectedOrder,
    setSelectedOrder,
    guestOrder,
    setGuestOrder,
    selectedMakerSlug,
    setSelectedMakerSlug,
    showSplash,
  };
}
