export function liveCategoryName(name, copy) { return copy ? ({ 'Praline boxes': 'علب البرالين', Truffles: 'ترافل', 'Dark bars': 'ألواح دارك', Gifts: 'هدايا' }[name] || name) : name; }
export function liveCategories(apiCatalog) { return apiCatalog?.categories || []; }
export function liveProducts(apiCatalog) { return apiCatalog?.products || []; }
