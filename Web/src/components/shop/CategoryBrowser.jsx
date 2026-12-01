import PageTitle from '../PageTitle';
import { liveCategories, liveProducts } from './catalogHelpers';

const A = '/assets/';

function CategoryBrowser({ apiCatalog, catalogError, onBack, onProducts }) { const items = liveCategories(apiCatalog); const products = liveProducts(apiCatalog); return <main className="page"><PageTitle title="Browse categories" onBack={onBack} /><p className="muted">Explore chocolate collections made for every occasion.</p>{catalogError && <p className="error-text" role="alert">{catalogError}</p>}{!catalogError && !apiCatalog && <p className="muted">Loading categories...</p>}<div className="category-grid large">{items.map((item) => { const count = products.filter((product) => product.categoryId === item.id || product.category?.id === item.id).length; return <button className="category-card" key={item.id} onClick={onProducts}><img src={`${A}${item.image}`} alt={item.name} /><strong>{item.name}</strong><small>{count} products ·</small></button>; })}</div></main>; }
export default CategoryBrowser;
