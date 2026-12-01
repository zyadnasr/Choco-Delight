function Section({ title, action, onClick, children }) { return <section className="checkout-section"><div className="section-head"><h2>{title}</h2>{action && <button className="text-button" onClick={onClick}>{action}</button>}</div>{children}</section>; }
export default Section;
