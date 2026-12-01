export function cartProducts(items, apiCatalog) {
  const products = apiCatalog?.products || [];
  return items.map((item) => {
    const product = products.find((candidate) => candidate.id === item.productId || candidate.slug === item.productId);
    return product ? { ...item, product } : null;
  }).filter(Boolean);
}
