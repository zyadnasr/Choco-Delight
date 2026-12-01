import { useEffect, useState } from 'react';
import PageTitle from '../PageTitle';
import { fetchAdminCoupons, fetchAdminCustomers, fetchAdminDashboard, fetchAdminDeliveryPolicy, fetchAdminLoyaltyConfig, fetchAdminOrders, fetchCatalog, fetchMakers, createAdminCoupon, updateAdminCoupon, updateAdminDeliveryPolicy, updateAdminLoyaltyConfig, updateAdminOrderStatus } from '../../services/catalog';

function AdminStoreSettingsSection({ rtl, token, onSessionExpired }) {
  const t = rtl ? { title: 'إعدادات المتجر', body: 'ملخص حي لإعدادات التشغيل المستخدمة في الـ Checkout والولاء.', loading: 'جارٍ تحميل إعدادات المتجر...', error: 'تعذر تحميل إعدادات المتجر.', delivery: 'التوصيل', fee: 'رسوم التوصيل', threshold: 'حد التوصيل المجاني', cash: 'الدفع عند الاستلام', loyalty: 'الولاء', points: 'كل نقطة لكل جنيه', reward: 'حد المكافأة', enabled: 'مفعل', disabled: 'متوقف', none: 'غير محدد' } : { title: 'Store settings', body: 'Live operational settings used by checkout and loyalty.', loading: 'Loading store settings...', error: 'Could not load store settings.', delivery: 'Delivery', fee: 'Delivery fee', threshold: 'Free delivery threshold', cash: 'Cash on delivery', loyalty: 'Loyalty', points: 'EGP per point', reward: 'Reward threshold', enabled: 'Enabled', disabled: 'Disabled', none: 'Not set' };
  const [settings, setSettings] = useState(null); const [error, setError] = useState('');
  useEffect(() => { if (!token) return undefined; Promise.all([fetchAdminDeliveryPolicy(token), fetchAdminLoyaltyConfig(token)]).then(([delivery, loyalty]) => setSettings({ delivery, loyalty })).catch((err) => { if (err.status === 401) onSessionExpired(); else setError(err.message || t.error); }); return undefined; }, [token, onSessionExpired, t.error]);
  if (!settings && !error) return <section className="admin-figma-card admin-live-section"><p className="admin-figma-empty">{t.loading}</p></section>;
  if (error) return <section className="admin-figma-card admin-live-section"><h2>{t.title}</h2><p className="admin-figma-message" role="alert">{error}</p></section>;
  const { delivery, loyalty } = settings;
  return <section className="admin-live-section"><div><h2>{t.title}</h2><p>{t.body}</p></div><div className="admin-settings-summary-grid"><article className="admin-figma-card"><h3>{t.delivery}</h3><div><span>{t.fee}</span><b>{delivery.deliveryFee} EGP</b></div><div><span>{t.threshold}</span><b>{delivery.freeDeliveryThreshold ?? t.none}</b></div><div><span>{t.cash}</span><b className={delivery.cashOnDeliveryEnabled ? 'green' : 'muted'}>{delivery.cashOnDeliveryEnabled ? t.enabled : t.disabled}</b></div></article><article className="admin-figma-card"><h3>{t.loyalty}</h3><div><span>{t.points}</span><b>{loyalty.pointsPerUnit}</b></div><div><span>{t.reward}</span><b>{loyalty.rewardThreshold}</b></div><div><span>{rtl ? 'المكافأة' : 'Reward'}</span><b>{loyalty.rewardLabel}</b></div></article></div></section>;
}

export default AdminStoreSettingsSection;
