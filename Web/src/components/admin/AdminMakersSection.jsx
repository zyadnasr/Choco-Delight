import { useEffect, useState } from 'react';
import PageTitle from '../PageTitle';
import { fetchAdminCoupons, fetchAdminCustomers, fetchAdminDashboard, fetchAdminDeliveryPolicy, fetchAdminLoyaltyConfig, fetchAdminOrders, fetchCatalog, fetchMakers, createAdminCoupon, updateAdminCoupon, updateAdminDeliveryPolicy, updateAdminLoyaltyConfig, updateAdminOrderStatus } from '../../services/catalog';

function AdminMakersSection({ rtl }) {
  const t = rtl ? { title: 'الصنّاع والموردون', body: 'بيانات الصنّاع والمنتجات النشطة من المصدر الحالي.', loading: 'جارٍ تحميل الصنّاع...', error: 'تعذر تحميل الصنّاع.', products: 'منتجات' } : { title: 'Makers & suppliers', body: 'Makers and active products from the current source.', loading: 'Loading makers...', error: 'Could not load makers.', products: 'products' };
  const [makers, setMakers] = useState(null); const [error, setError] = useState('');
  useEffect(() => { fetchMakers().then(setMakers).catch((err) => setError(err.message || t.error)); }, [t.error]);
  if (error) return <section className="admin-figma-card admin-live-section"><h2>{t.title}</h2><p className="admin-figma-message" role="alert">{error}</p></section>;
  if (!makers) return <section className="admin-figma-card admin-live-section"><p className="admin-figma-empty">{t.loading}</p></section>;
  return <section className="admin-live-section"><div className="admin-live-section-heading"><div><h2>{t.title}</h2><p>{t.body}</p></div><b>{makers.length}</b></div><div className="admin-live-grid">{makers.map((maker) => <article className="admin-figma-card admin-live-card admin-maker-live-card" key={maker.id}><div className="admin-maker-avatar">{maker.name?.slice(0, 1).toUpperCase()}</div><div><h3>{maker.name}</h3><p>{maker.products?.length || 0} {t.products} · ★ {maker.rating}</p><small>{maker.description || ''}</small></div></article>)}</div></section>;
}

export default AdminMakersSection;
