import { liveCategories, liveCategoryName } from './catalogHelpers';

const A = '/assets/';

function LiveCategories({ copy, apiCatalog, catalogError, onBack, onProduct }) {
  const t = copy ? { title: 'تصفح تصنيفات الشوكولاتة', body: 'اختار مجموعة لاستكشاف المنتجات المتاحة.', browse: 'تصفح المنتجات', wholesale: 'تسوق بالجملة', wholesaleBody: 'الحد الأدنى للطلب يحتاج موافقة المالك قبل تفعيله.' } : { title: 'Browse chocolate categories', body: 'Choose a category to explore available products.', browse: 'Browse products', wholesale: 'Wholesale shopping', wholesaleBody: 'The minimum order quantity needs owner approval before checkout is enabled.' };
  return <main className="page categories-page"><div className="categories-intro"><h1>{t.title}</h1><p className="muted">{t.body}</p></div>{catalogError && <p className="error-text" role="alert">{catalogError}</p>}{!catalogError && !apiCatalog && <p className="muted">{copy ? 'جارٍ تحميل التصنيفات...' : 'Loading categories...'}</p>}<div className="category-grid large">{liveCategories(apiCatalog).map((item) => <button className="category-card" key={item.id} onClick={onProduct}><img src={`${A}${item.image}`} alt={liveCategoryName(item.name, copy)} /><div className="category-card-copy"><strong>{liveCategoryName(item.name, copy)}</strong><span>{t.browse}</span></div></button>)}</div><section className="wholesale-banner"><strong>{t.wholesale}</strong><small>{t.wholesaleBody}</small></section></main>;
}
export default LiveCategories;
