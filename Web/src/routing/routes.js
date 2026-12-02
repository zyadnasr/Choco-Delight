export const routePaths = {
  home: '/', categories: '/categories', 'category-products': '/categories/products', 'category-browser': '/gifts',
  product: '/products', search: '/search', cart: '/cart', checkout: '/checkout', address: '/checkout/address', payment: '/checkout/payment',
  'sign-in-email': '/sign-in', 'sign-in-phone': '/sign-in/phone', 'create-account': '/create-account', orders: '/orders',
  'order-details': '/orders/details', account: '/account', addresses: '/account/addresses', 'address-manager': '/account/addresses/edit', settings: '/settings', loyalty: '/loyalty',
  'maker-collections': '/makers', 'maker-details': '/makers/details', 'order-received': '/order-received', help: '/help', contact: '/contact', admin: '/admin',
};

export function routeFromLocation() {
  const path = window.location.pathname.replace(/\/+$/, '') || '/';
  if (path === '/') return { page: 'home' };
  if (path.startsWith('/products/')) return { page: 'product', slug: decodeURIComponent(path.slice('/products/'.length)) || 'dark-70' };
  if (path.startsWith('/orders/') && path !== '/orders/details') return { page: 'order-details' };
  const match = Object.entries(routePaths).find(([, route]) => route === path);
  return match ? { page: match[0] } : { page: 'home' };
}

export function pathForPage(page, options = {}) {
  if (page === 'product') return routePaths.product + '/' + encodeURIComponent(options.slug || 'dark-70');
  if (page === 'order-details' && options.orderId) return routePaths.orders + '/' + encodeURIComponent(options.orderId);
  return routePaths[page] || routePaths.home;
}
