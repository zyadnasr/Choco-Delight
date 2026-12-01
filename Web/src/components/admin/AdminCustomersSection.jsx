import { useEffect, useState } from 'react';
import PageTitle from '../PageTitle';
import { fetchAdminCoupons, fetchAdminCustomers, fetchAdminDashboard, fetchAdminDeliveryPolicy, fetchAdminLoyaltyConfig, fetchAdminOrders, fetchCatalog, fetchMakers, createAdminCoupon, updateAdminCoupon, updateAdminDeliveryPolicy, updateAdminLoyaltyConfig, updateAdminOrderStatus } from '../../services/catalog';

function AdminCustomersSection({ rtl, token, onSessionExpired }) {
  const t = rtl ? { title: 'العملاء والحسابات', body: 'الحسابات المسجلة وملخص الطلبات من قاعدة البيانات.', loading: 'جارٍ تحميل العملاء...', error: 'تعذر تحميل العملاء.', orders: 'طلبات', spent: 'إجمالي الإنفاق', noCustomers: 'لا توجد حسابات عملاء بعد.' } : { title: 'Customers & accounts', body: 'Registered accounts and order summaries from the database.', loading: 'Loading customers...', error: 'Could not load customers.', orders: 'orders', spent: 'total spent', noCustomers: 'No customer accounts yet.' };
  const [customers, setCustomers] = useState(null); const [error, setError] = useState('');
  useEffect(() => { if (!token) return undefined; fetchAdminCustomers(token).then(setCustomers).catch((err) => { if (err.status === 401) { onSessionExpired(); return; } setError(err.status === 403 ? (rtl ? 'ليس لديك صلاحية الإدارة.' : 'You do not have admin access.') : err.message || t.error); setCustomers([]); }); return undefined; }, [token, onSessionExpired, rtl, t.error]);
  if (!customers && !error) return <section className="admin-figma-card admin-live-section"><p className="admin-figma-empty">{t.loading}</p></section>;
  if (error && !customers?.length) return <section className="admin-figma-card admin-live-section"><h2>{t.title}</h2><p className="admin-figma-message" role="alert">{error}</p></section>;
  return <section className="admin-live-section"><div className="admin-live-section-heading"><div><h2>{t.title}</h2><p>{t.body}</p></div><b>{customers.length}</b></div>{!customers.length ? <p className="admin-figma-empty">{t.noCustomers}</p> : <div className="admin-customers-list">{customers.map((customer) => <article className="admin-figma-card admin-customer-row" key={customer.id}><div className="admin-maker-avatar">{customer.name?.slice(0, 1).toUpperCase()}</div><div className="admin-customer-copy"><h3>{customer.name}</h3><p>{customer.email}</p><small>{customer.ordersCount} {t.orders} · {Number(customer.totalSpent).toLocaleString()} EGP {t.spent}</small></div><time>{new Intl.DateTimeFormat(rtl ? 'ar-EG' : 'en-GB', { day: '2-digit', month: 'short', year: 'numeric' }).format(new Date(customer.createdAt))}</time></article>)}</div>}</section>;
}

export default AdminCustomersSection;
