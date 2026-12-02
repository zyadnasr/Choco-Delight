import { useCallback, useEffect, useState } from 'react';
import { fetchAddresses, saveAddress } from '../services/catalog';

function formatAddress(value) {
  return [value.city, value.street, value.building, value.details].filter(Boolean).join(', ');
}

export default function useAddress({ token, onSessionExpired }) {
  const [address, setAddress] = useState(() => window.localStorage.getItem('choco-delight-address-v1') || '');
  const [editingAddress, setEditingAddress] = useState(null);

  useEffect(() => {
    window.localStorage.setItem('choco-delight-address-v1', address);
  }, [address]);

  useEffect(() => {
    if (!token) return undefined;
    fetchAddresses(token)
      .then((addresses) => {
        const saved = addresses[0];
        if (saved) setAddress(formatAddress(saved));
      })
      .catch((error) => {
        if (error.status === 401) onSessionExpired();
      });
    return undefined;
  }, [token]);

  const saveAddressValue = useCallback(async (nextAddress) => {
    if (token) {
      const saved = await saveAddress(token, nextAddress.label, nextAddress);
      setAddress(formatAddress(saved));
    } else {
      setAddress(formatAddress(nextAddress));
    }
  }, [token]);

  return { address, setAddress, editingAddress, setEditingAddress, saveAddressValue };
}
