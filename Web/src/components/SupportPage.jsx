import PageTitle from './PageTitle';

export default function SupportPage({ rtl, type, onBack }) {
  const help = type === 'help';
  const supportEmail = import.meta.env.VITE_SUPPORT_EMAIL || '';
  const t = rtl ? {
    helpTitle: 'مركز المساعدة', contactTitle: 'تواصل معنا', helpBody: 'إجابات سريعة عن الطلبات والدفع والتوصيل.', contactBody: 'لو محتاج مساعدة في طلبك، تواصل مع فريق الدعم مباشرة.', orders: 'الطلبات', ordersBody: 'تابع حالة الطلب من صفحة طلباتي بعد تسجيل الدخول.', payment: 'الدفع', paymentBody: 'الدفع عند الاستلام متاح حسب سياسة المتجر الحالية.', delivery: 'التوصيل', deliveryBody: 'رسوم التوصيل والحد المجاني تظهر تلقائيًا في السلة وإتمام الطلب.', email: 'راسل الدعم', notConfigured: 'لم يتم إعداد بريد الدعم بعد.'
  } : {
    helpTitle: 'Help center', contactTitle: 'Contact us', helpBody: 'Quick answers about orders, payment and delivery.', contactBody: 'Need help with an order? Contact the support team directly.', orders: 'Orders', ordersBody: 'Track your order from My orders after signing in.', payment: 'Payment', paymentBody: 'Cash on delivery is available according to the current store policy.', delivery: 'Delivery', deliveryBody: 'Delivery fees and free-delivery thresholds are calculated in the cart and checkout.', email: 'Email support', notConfigured: 'Support email is not configured yet.'
  };
  return <main className="page support-page"><PageTitle title={help ? t.helpTitle : t.contactTitle} onBack={onBack} /><p className="muted">{help ? t.helpBody : t.contactBody}</p>{help ? <div className="support-grid"><article className="admin-figma-card"><h2>{t.orders}</h2><p>{t.ordersBody}</p></article><article className="admin-figma-card"><h2>{t.payment}</h2><p>{t.paymentBody}</p></article><article className="admin-figma-card"><h2>{t.delivery}</h2><p>{t.deliveryBody}</p></article></div> : <section className="admin-figma-card support-contact-card"><h2>{t.email}</h2>{supportEmail ? <a className="button primary" href={`mailto:${supportEmail}`}>{supportEmail}</a> : <p className="muted">{t.notConfigured}</p>}</section>}</main>;
}
