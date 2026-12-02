import { useEffect, useState } from 'react';
import { fetchCatalog, fetchCheckoutConfig, fetchMakers } from '../services/catalog';

export default function useCatalogData() {
  const [apiCatalog, setApiCatalog] = useState(null);
  const [apiCatalogError, setApiCatalogError] = useState('');
  const [apiMakers, setApiMakers] = useState(null);
  const [apiMakersError, setApiMakersError] = useState('');
  const [checkoutConfig, setCheckoutConfig] = useState(null);
  const [checkoutConfigError, setCheckoutConfigError] = useState('');

  useEffect(() => {
    fetchCatalog()
      .then((data) => {
        setApiCatalog(data);
        setApiCatalogError('');
      })
      .catch((error) => setApiCatalogError(error.message));
  }, []);

  useEffect(() => {
    fetchMakers()
      .then((data) => {
        setApiMakers(data);
        setApiMakersError('');
      })
      .catch((error) => setApiMakersError(error.message));
  }, []);

  useEffect(() => {
    fetchCheckoutConfig()
      .then((data) => {
        setCheckoutConfig(data);
        setCheckoutConfigError('');
      })
      .catch((error) => setCheckoutConfigError(error.message));
  }, []);

  return {
    apiCatalog,
    apiCatalogError,
    apiMakers,
    apiMakersError,
    checkoutConfig,
    checkoutConfigError,
  };
}
