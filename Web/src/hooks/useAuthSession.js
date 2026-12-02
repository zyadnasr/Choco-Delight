import { useCallback, useEffect, useState } from 'react';
import { clearAuthSession, isAuthTokenExpired, loadAuthSession, loginUser, registerUser, saveAuthSession } from '../services/catalog';

export default function useAuthSession({ navigate }) {
  const [authSession, setAuthSession] = useState(loadAuthSession);

  const expireSession = useCallback(() => {
    clearAuthSession();
    setAuthSession(null);
    navigate('sign-in-email');
  }, [navigate]);

  const login = useCallback(async (email, password) => {
    const data = await loginUser(email, password);
    saveAuthSession(data);
    setAuthSession(data);
    return data;
  }, []);

  const register = useCallback(async (name, email, password) => {
    const data = await registerUser(name, email, password);
    saveAuthSession(data);
    setAuthSession(data);
    return data;
  }, []);

  const logout = useCallback(() => {
    clearAuthSession();
    setAuthSession(null);
    navigate('home');
  }, [navigate]);

  useEffect(() => {
    if (!authSession?.token) return undefined;
    const checkSession = () => {
      if (isAuthTokenExpired(authSession.token)) expireSession();
    };
    checkSession();
    const interval = window.setInterval(checkSession, 30_000);
    window.addEventListener('focus', checkSession);
    return () => {
      window.clearInterval(interval);
      window.removeEventListener('focus', checkSession);
    };
  }, [authSession?.token, expireSession]);

  return { authSession, expireSession, login, register, logout };
}
