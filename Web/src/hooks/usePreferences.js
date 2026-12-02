import { useCallback, useEffect, useState } from 'react';
import { fetchPreferences, updatePreferences } from '../services/catalog';

export default function usePreferences({ token, onSessionExpired }) {
  const [dark, setDark] = useState(() => window.localStorage.getItem('choco-delight-theme-v1') === 'dark');
  const [rtl, setRtl] = useState(() => window.localStorage.getItem('choco-delight-language-v1') === 'ar');
  const [notifications, setNotifications] = useState(true);

  const syncPreferences = useCallback((next) => {
    if (!token) return;
    updatePreferences(token, next).catch((error) => {
      if (error.status === 401) onSessionExpired();
    });
  }, [token, onSessionExpired]);

  const changeTheme = useCallback((nextDark) => {
    setDark(nextDark);
    syncPreferences({ theme: nextDark ? 'dark' : 'light' });
  }, [syncPreferences]);

  const changeLanguage = useCallback((nextRtl) => {
    setRtl(nextRtl);
    syncPreferences({ language: nextRtl ? 'ar' : 'en' });
  }, [syncPreferences]);

  const changeNotifications = useCallback((nextValue) => {
    setNotifications(nextValue);
    syncPreferences({ notifications: nextValue });
  }, [syncPreferences]);

  useEffect(() => {
    window.localStorage.setItem('choco-delight-theme-v1', dark ? 'dark' : 'light');
  }, [dark]);

  useEffect(() => {
    window.localStorage.setItem('choco-delight-language-v1', rtl ? 'ar' : 'en');
  }, [rtl]);

  useEffect(() => {
    if (!token) return undefined;
    fetchPreferences(token)
      .then((preferences) => {
        setDark(preferences.theme === 'dark');
        setRtl(preferences.language === 'ar');
        setNotifications(preferences.notifications);
      })
      .catch((error) => {
        if (error.status === 401) onSessionExpired();
      });
    return undefined;
  }, [token]);

  return { dark, rtl, notifications, changeTheme, changeLanguage, changeNotifications };
}
