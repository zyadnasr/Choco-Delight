import { useCallback, useEffect, useMemo, useState } from 'react';
import { pathForPage, routeFromLocation } from '../routing/routes';

export default function useNavigation() {
  const initialRoute = useMemo(routeFromLocation, []);
  const [page, setPage] = useState(initialRoute.page);
  const [selectedProductSlug, setSelectedProductSlug] = useState(initialRoute.slug || 'dark-70');
  const [searchQuery, setSearchQuery] = useState('');

  const navigate = useCallback((nextPage, options = {}, replace = false) => {
    const nextPath = pathForPage(nextPage, options);
    if (window.location.pathname !== nextPath) {
      window.history[replace ? 'replaceState' : 'pushState']({}, '', nextPath);
    }
    if (options.slug) setSelectedProductSlug(options.slug);
    if (options.query !== undefined) setSearchQuery(options.query);
    setPage(nextPage);
  }, []);

  const openProduct = useCallback((slug = 'dark-70') => navigate('product', { slug }), [navigate]);

  useEffect(() => {
    const input = document.querySelector('.header-search input');
    if (!input) return undefined;
    const submitSearch = (event) => {
      if (event.key !== 'Enter') return;
      event.preventDefault();
      const query = input.value.trim();
      if (query) navigate('search', { query });
    };
    input.addEventListener('keydown', submitSearch);
    return () => input.removeEventListener('keydown', submitSearch);
  }, [page, navigate]);

  useEffect(() => {
    const handlePopState = () => {
      const nextRoute = routeFromLocation();
      if (nextRoute.slug) setSelectedProductSlug(nextRoute.slug);
      setPage(nextRoute.page);
    };
    window.addEventListener('popstate', handlePopState);
    return () => window.removeEventListener('popstate', handlePopState);
  }, []);

  useEffect(() => {
    window.scrollTo({ top: 0, behavior: 'smooth' });
  }, [page]);

  return { page, selectedProductSlug, searchQuery, navigate, openProduct };
}
