import { useEffect, useState } from 'react';
import PageTitle from '../PageTitle';
import { saveAddress } from '../../services/catalog';

function SavedAddressForm({ rtl, token, initialAddress, onSessionExpired, onBack, onSaved }) {
  const t = rtl ? { title: initialAddress ? 'تعديل العنوان' : 'إضافة عنوان', intro: 'احفظ عنوان التوصيل من حسابك لاستخدامه لاحقًا.', label: 'نوع العنوان', home: 'المنزل', work: 'العمل', other: 'آخر', city: 'المدينة', street: 'الشارع', building: 'المبنى / الدور', details: 'تفاصيل إضافية', save: 'حفظ العنوان', saving: 'جارٍ الحفظ...', required: 'أدخل المدينة والشارع.' } : { title: initialAddress ? 'Edit address' : 'Add address', intro: 'Save a delivery address to reuse it later.', label: 'Address type', home: 'Home', work: 'Work', other: 'Other', city: 'City', street: 'Street', building: 'Building / floor', details: 'Additional details', save: 'Save address', saving: 'Saving...', required: 'Enter a city and street.' };
  const [label, setLabel] = useState(initialAddress?.label || 'home');
  const [city, setCity] = useState(initialAddress?.city || '');
  const [street, setStreet] = useState(initialAddress?.street || '');
  const [building, setBuilding] = useState(initialAddress?.building || '');
  const [details, setDetails] = useState(initialAddress?.details || '');
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const submit = async (event) => { event.preventDefault(); if (!city.trim() || !street.trim()) { setError(t.required); return; } if (!token) return; setSaving(true); setError(''); try { await saveAddress(token, label, { label, city: city.trim(), street: street.trim(), building: building.trim(), details: details.trim() }); onSaved(); } catch (err) { if (err.status === 401) { onSessionExpired(); return; } setError(err.message || t.required); } finally { setSaving(false); } };
  return <main className="page address-page"><PageTitle title={t.title} onBack={onBack} /><form className="address-form" onSubmit={submit}><p className="muted">{t.intro}</p><h3>{t.label}</h3><div className="chips">{[['home', t.home], ['work', t.work], ['other', t.other]].map(([value, text]) => <button type="button" className={label === value ? 'selected' : ''} key={value} onClick={() => setLabel(value)}>{text}</button>)}</div><label className="address-field"><span>{t.city}</span><input value={city} onChange={(event) => setCity(event.target.value)} /></label><label className="address-field"><span>{t.street}</span><input value={street} onChange={(event) => setStreet(event.target.value)} /></label><label className="address-field"><span>{t.building}</span><input value={building} onChange={(event) => setBuilding(event.target.value)} /></label><label className="address-field"><span>{t.details}</span><input value={details} onChange={(event) => setDetails(event.target.value)} /></label>{error && <p className="error-text" role="alert">{error}</p>}<button className="button primary" type="submit" disabled={saving}>{saving ? t.saving : t.save}</button></form></main>;
}

export default SavedAddressForm;
