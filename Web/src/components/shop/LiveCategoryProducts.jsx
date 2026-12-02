import { liveProducts } from './catalogHelpers';

const A = '/assets/';

function LiveCategoryProducts({ rtl, apiCatalog, catalogError, onBack, onProduct, onAdd }) {
  const products = liveProducts(apiCatalog);
  const t = rtl ? { title: 'منتجات الشوكولاتة الدارك', intro: 'قارن المنتجات والصور والأسعار بالجنيه المصري.', all: 'الكل', cocoa: 'كاكاو 70٪', caramel: 'كراميل', hazelnut: 'بندق', pistachio: 'فستق', add: 'أضف للسلة' } : { title: 'Dark chocolate products', intro: 'Compare products, images and prices in Egyptian pounds.', all: 'All', cocoa: '70% cocoa', caramel: 'Caramel', hazelnut: 'Hazelnut', pistachio: 'Pistachio', add: 'Add to cart' };
  const names = rtl ? { '70% Dark Chocolate Bars': 'ألواح شوكولاتة دارك 70٪', 'Sea Salt Dark Chocolate': 'شوكولاتة دارك بملح البحر', 'Cocoa Nib Truffles': 'ترافل بحبيبات الكاكاو', 'Classic Praline Box': 'علبة برالين كلاسيكية' } : {};
  return <main className="page products-page"><div className="products-heading"><h1>{t.title}</h1><p className="muted products-intro">{t.intro}</p></div>{catalogError && <p className="error-text" role="alert">{catalogError}</p>}{!catalogError && !apiCatalog && <p className="muted">{rtl ? 'جارٍ تحميل المنتجات...' : 'Loading products...'}</p>}<div className="product-filters" role="list" aria-label={rtl ? 'فلاتر المنتجات' : 'Product filters'}><span className="active">{t.all}</span><span>{t.cocoa}</span><span>{t.caramel}</span><span>{t.hazelnut}</span><span>{t.pistachio}</span></div><div className="product-listing-grid">{products.slice(0, 4).map((product) => <article className="product-listing-card" key={product.id}><button className="product-listing-main" onClick={() => onProduct(product.slug || product.id)}><img src={`${A}${product.image}`} alt={names[product.title] || product.title} /><strong>{names[product.title] || product.title}</strong><span>EGP {product.price}</span></button><button className="add-product-button" onClick={() => onAdd(product.id)}>{t.add}</button></article>)}</div></main>;
}
export default LiveCategoryProducts;
