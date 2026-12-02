import HomeProductCard from './HomeProductCard';
import { liveProducts } from './catalogHelpers';

const A = '/assets/';

function LiveHome({ copy, apiCatalog, catalogError, onProduct, onCategories, onAccount, onCreateAccount }) {
  const t = copy ? { heroTitle: 'تسوّق فورًا — الحساب اختياري', heroCopy: 'تصفح المنتجات والأسعار والصنّاع كزائر. سجّل الدخول أو أنشئ حسابًا في أي وقت.', browseTitle: 'تصفح التصنيفات والمنتجات بدون تسجيل', browseBody: 'اكتشف المنتجات والأسعار والتفاصيل.', signIn: 'تسجيل الدخول (اختياري)', createAccount: 'إنشاء حساب (اختياري)', categories: ['ألواح الشوكولاتة', 'ترافل وبرالين', 'اختيارات الهدايا', 'للمشاركة'], productsTitle: 'منتجات للاستكشاف', viewProducts: 'عرض المنتجات', details: 'تفاصيل المنتج' } : { heroTitle: 'Shop right away — an account is optional', heroCopy: 'Browse products, prices and makers as a guest. Sign in or create an account whenever you need.', browseTitle: 'Browse categories and products without signing in', browseBody: 'Explore product photos, prices and details.', signIn: 'Sign in (optional)', createAccount: 'Create an account (optional)', categories: ['Chocolate bars', 'Truffles & pralines', 'Gift picks', 'Sharing boxes'], productsTitle: 'Products to explore', viewProducts: 'View products', details: 'Product details' };
  const products = liveProducts(apiCatalog);
  const localizedProductNames = { '70% Dark Chocolate Bars': 'ألواح شوكولاتة دارك 70٪', 'Sea Salt Dark Chocolate': 'شوكولاتة دارك بملح البحر', 'Cocoa Nib Truffles': 'ترافل بحبيبات الكاكاو', 'Classic Praline Box': 'علبة برالين كلاسيكية' };
  return <main className="home-page">
    <section className="home-guest-hero"><div className="home-guest-image"><img src={`${A}praline-box.png`} alt={copy ? 'علبة برالين فاخرة' : 'Luxury assorted praline box'} /></div><div className="home-guest-copy"><h1>{t.heroTitle}</h1><p>{t.heroCopy}</p><h2>{t.browseTitle}</h2><p>{t.browseBody}</p><div className="home-guest-actions"><button className="button outline" onClick={onAccount}>{t.signIn}</button><button className="button primary" onClick={onCreateAccount}>{t.createAccount}</button></div></div></section>
    <section className="home-category-chips">{t.categories.map((label) => <button key={label} onClick={onCategories}>{label}</button>)}</section>
    <section className="home-products-section"><div className="section-head"><div><h2>{t.productsTitle}</h2><button className="text-button" onClick={() => onProduct()}>{t.viewProducts}</button></div></div>{catalogError && <p className="error-text" role="alert">{catalogError}</p>}{!catalogError && !apiCatalog && <p className="muted">{copy ? 'جارٍ تحميل المنتجات...' : 'Loading products...'}</p>}<div className="product-grid">{products.slice(0, 4).map((product) => <HomeProductCard key={product.id} image={product.image} title={copy ? (localizedProductNames[product.title] || product.title) : product.title} price={`${product.price} EGP`} details={t.details} onClick={() => onProduct(product.slug || product.id)} />)}</div></section>
  </main>;
}
export default LiveHome;
