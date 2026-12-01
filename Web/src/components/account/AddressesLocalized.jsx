import { useEffect, useState } from 'react';
import PageTitle from '../PageTitle';
import { fetchAddresses } from '../../services/catalog';

function AddressesLocalized({ rtl, token, onSessionExpired, onBack, onAdd, onEdit }) {
  const t = rtl ? { title: 'العناوين المحفوظة', add: 'إضافة عنوان', loading: 'جارٍ تحميل العناوين...', empty: 'لا توجد عناوين محفوظة بعد.', error: 'تعذر تحميل العناوين.', home: 'المنزل', work: 'العمل', other: 'آخر', noDetails: 'بدون تفاصيل إضافية' } : { title: 'Saved addresses', add: 'Add address', loading: 'Loading saved addresses...', empty: 'No saved addresses yet.', error: 'Could not load addresses.', home: 'Home', work: 'Work', other: 'Other', noDetails: 'No additional details' };
  const [addresses, setAddresses] = useState(null);
  const [error, setError] = useState('');
  useEffect(() => {
    if (!token) return undefined;
    fetchAddresses(token).then((data) => { setAddresses(data); setError(''); }).catch((err) => { if (err.status === 401) { onSessionExpired(); return; } setError(err.message || t.error); setAddresses([]); });
    return undefined;
  }, [token, onSessionExpired, t.error]);
  const labelFor = (label) => label === 'home' ? t.home : label === 'work' ? t.work : t.other;
  return <main className="page addresses-page"><PageTitle title={t.title} onBack={onBack} /><div className="section-head"><p className="muted">{rtl ? 'استخدم العناوين المحفوظة أثناء إتمام الطلب.' : 'Use your saved addresses during checkout.'}</p><button className="button primary" onClick={onAdd}>{t.add}</button></div>{error && <p className="error-text" role="alert">{error}</p>}{!token && <p className="muted">{rtl ? 'سجل الدخول لإدارة عناوينك.' : 'Sign in to manage your addresses.'}</p>}{token && !addresses && <p className="muted">{t.loading}</p>}{token && addresses?.length === 0 && !error && <p className="notice">{t.empty}</p>}<div className="addresses-list">{addresses?.map((savedAddress) => <button className="saved-address-card" key={savedAddress.id || savedAddress.label} onClick={() => onEdit(savedAddress)}><span className="menu-row-icon">⌖</span><span className="saved-address-copy"><b>{labelFor(savedAddress.label)}</b><span>{[savedAddress.city, savedAddress.street, savedAddress.building].filter(Boolean).join(', ')}</span><small>{savedAddress.details || t.noDetails}</small></span><span className="menu-row-arrow">›</span></button>)}</div></main>;
}

export default AddressesLocalized;
