const A = '/assets/';

function ProductCard({ image, title, price, onClick }) { return <button className="product-card" onClick={onClick}><img src={`${A}${image}`} /><strong>{title}</strong><span>{price}</span><small>★★★★★ 4.8</small></button>; }
export default ProductCard;
