import { useEffect, useState } from 'react';
import PageTitle from '../PageTitle';
import { fetchLoyalty, redeemLoyalty } from '../../services/catalog';

function Loyalty({ rtl, token, onSessionExpired, onBack }) {
  const t = rtl
    ? { title: 'الولاء', eyebrow: 'مكافآت Choco Delight', points: 'نقطة', next: 'نقطة حتى مكافأتك القادمة', progress: 'التقدم نحو المكافأة التالية', how: 'كيف تعمل؟', point: 'نقطة واحدة', per: 'لكل ١٠ جنيه', delivery: 'توصيل مجاني', deliveryNote: 'على طلبات المكافآت', offers: 'عروض الأعضاء', history: 'ملخص المكافآت', earned: 'النقاط المكتسبة من الطلبات', reward: 'المكافأة القادمة', active: 'قيد التقدم', login: 'سجل الدخول لعرض نقاطك', loading: 'جارٍ تحميل المكافآت...' }
    : { title: 'Loyalty', eyebrow: 'Choco Delight rewards', points: 'points', next: 'points until your next reward', progress: 'Progress to your next reward', how: 'How it works', point: '1 point', per: 'for every 10 EGP', delivery: 'Free delivery', deliveryNote: 'on reward orders', offers: 'Member offers', history: 'Rewards summary', earned: 'Points earned from orders', reward: 'Next reward', active: 'In progress', redeem: 'Redeem points', redeemed: 'Coupon created', login: 'Sign in to view your points', loading: 'Loading your rewards...' };
  const [loyalty, setLoyalty] = useState(null); const [redeeming, setRedeeming] = useState(false); const [redeemed, setRedeemed] = useState('');
  const [error, setError] = useState('');

  useEffect(() => {
    if (!token) return;
    fetchLoyalty(token).then(setLoyalty).catch((err) => {
      if (err.status === 401) {
        onSessionExpired();
        return;
      }
      setError(err.message);
    });
  }, [token, onSessionExpired]);

  const points = loyalty?.points || 0;
  const target = loyalty?.target || 1;
  const remaining = Math.max(target - points, 0);
  const progress = Math.min((points / target) * 100, 100);

  return <main className="page loyalty-page">
    <PageTitle title={t.title} onBack={onBack} />
    {!token && <p className="muted">{t.login}</p>}
    {token && !loyalty && !error && <p className="muted">{t.loading}</p>}
    {error && <p className="error-text" role="alert">{error}</p>}
    {token && loyalty && <>
      <section className="loyalty-card"><p className="eyebrow">{t.eyebrow}</p><h1>{points.toLocaleString()} {t.points}</h1><p>{remaining.toLocaleString()} {t.next}</p><div className="loyalty-progress-label"><span>{t.progress}</span><b>{points.toLocaleString()} / {target.toLocaleString()}</b></div><div className="progress" role="progressbar" aria-valuenow={points} aria-valuemin="0" aria-valuemax={target} style={{ '--loyalty-progress': `${progress}%` }}><span /></div></section>
      <section className="loyalty-summary"><h2>{t.history}</h2><div className="loyalty-summary-grid"><div><small>{t.earned}</small><b>{points.toLocaleString()}</b><span>{t.active}</span></div><div><small>{t.reward}</small><b>{loyalty.rewardLabel}</b><span>{remaining.toLocaleString()} {t.next}</span>{points >= target && <button type="button" className="button primary" disabled={redeeming} onClick={async () => { setRedeeming(true); setRedeemed(''); try { const result = await redeemLoyalty(token); setRedeemed(`${t.redeemed}: ${result.code} (-${result.discountPercent}%)`); const next = await fetchLoyalty(token); setLoyalty(next); } catch (err) { setRedeemed(err.message); } finally { setRedeeming(false); } }}>{redeeming ? '...' : t.redeem}</button>}{redeemed && <small className="green">{redeemed}</small>}</div></div></section>
    </>}
    <section className="loyalty-how"><h2>{t.how}</h2><div className="benefit-grid"><div><span className="benefit-icon">✦</span><b>{t.point}</b><small>{t.per}</small></div><div><span className="benefit-icon">⌖</span><b>{loyalty?.freeDeliveryEnabled ? t.delivery : (rtl ? 'التوصيل القياسي' : 'Standard delivery')}</b><small>{t.deliveryNote}</small></div><div><span className="benefit-icon">♢</span><b>{t.offers}</b><small>{loyalty?.memberOffersLabel || ''}</small></div></div></section>
  </main>;
}

export default Loyalty;
