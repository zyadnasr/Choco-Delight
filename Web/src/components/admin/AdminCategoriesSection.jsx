import { useEffect, useState } from 'react';
import PageTitle from '../PageTitle';
import { fetchAdminCoupons, fetchAdminCustomers, fetchAdminDashboard, fetchAdminDeliveryPolicy, fetchAdminLoyaltyConfig, fetchAdminOrders, fetchCatalog, fetchMakers, createAdminCoupon, updateAdminCoupon, updateAdminDeliveryPolicy, updateAdminLoyaltyConfig, updateAdminOrderStatus } from '../../services/catalog';

const A = '/assets/';

function AdminCategoriesSection({ rtl }) {
  const t = rtl ? { title: 'التصنيفات', body: 'التصنيفات والمنتجات المرتبطة بها من الكتالوج الحالي.', loading: 'جارٍ تحميل التصنيفات...', error: 'تعذر تحميل التصنيفات.', products: 'منتجات' } : { title: 'Categories', body: 'Categories and their products from the current catalog.', loading: 'Loading categories...', error: 'Could not load categories.', products: 'products' };
  const [catalog, setCatalog] = useState(null); const [error, setError] = useState('');
  useEffect(() => { fetchCatalog().then(setCatalog).catch((err) => setError(err.message || t.error)); }, [t.error]);
  if (error) return <section className="admin-figma-card admin-live-section"><h2>{t.title}</h2><p className="admin-figma-message" role="alert">{error}</p></section>;
  if (!catalog) return <section className="admin-figma-card admin-live-section"><p className="admin-figma-empty">{t.loading}</p></section>;
  return <section className="admin-live-section"><div className="admin-live-section-heading"><div><h2>{t.title}</h2><p>{t.body}</p></div><b>{catalog.categories.length}</b></div><div className="admin-live-grid">{catalog.categories.map((category) => { const count = catalog.products.filter((product) => product.categoryId === category.id || product.category?.id === category.id).length; return <article className="admin-figma-card admin-live-card" key={category.id}><img src={`${A}${category.image}`} alt={category.name} /><div><h3>{category.name}</h3><p>{count} {t.products}</p></div></article>; })}</div></section>;
}

export default AdminCategoriesSection;
