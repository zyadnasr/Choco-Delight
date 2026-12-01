const A = '/assets/';

function HomeProductCard({ image, title, price, details, onClick }) { return <article className="home-product-card"><button className="home-product-main" onClick={onClick}><img src={`${A}${image}`} alt={title} /><strong>{title}</strong><span>EGP {price.replace(' EGP', '')}</span></button><button className="home-product-details" onClick={onClick}>{details}</button></article>; }
export default HomeProductCard;
