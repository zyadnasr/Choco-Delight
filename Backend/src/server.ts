import 'dotenv/config';
import express from 'express';
import cors from 'cors';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { z } from 'zod';
import { PrismaClient } from '@prisma/client';

function serverlessDatabaseUrl() {
  const configuredUrl = process.env.DATABASE_URL;
  if (!configuredUrl || process.env.NODE_ENV === 'test') return configuredUrl;
  const databaseUrl = new URL(configuredUrl);
  if (!databaseUrl.searchParams.has('connection_limit')) databaseUrl.searchParams.set('connection_limit', '1');
  return databaseUrl.toString();
}

const prismaOptions = process.env.DATABASE_URL && process.env.NODE_ENV !== 'test'
  ? { datasources: { db: { url: serverlessDatabaseUrl() } } }
  : undefined;
export const prisma = new PrismaClient(prismaOptions);
export const app = express();
export default app;
const port = Number(process.env.PORT || 4000);
const jwtSecret = process.env.JWT_SECRET;

if (process.env.NODE_ENV !== 'test' && (!jwtSecret || jwtSecret.length < 32)) {
  throw new Error('JWT_SECRET must be configured with at least 32 characters');
}

const signingSecret = jwtSecret || 'test-only-secret';
const configuredOrigins = (process.env.WEB_ORIGINS || process.env.WEB_ORIGIN || '')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);
const allowedOrigins = Array.from(new Set(['https://choco-delight-web.vercel.app', 'http://localhost:5173', 'http://127.0.0.1:5173', 'http://127.0.0.1:4173', ...configuredOrigins]));

app.use(cors({ origin: (origin, callback) => { if (!origin || allowedOrigins.includes(origin)) return callback(null, true); return callback(new Error('Origin not allowed by CORS')); } }));
app.use(express.json());

export function signUser(user: { id: string; role: string; email: string }) {
  return jwt.sign({ sub: user.id, role: user.role, email: user.email }, signingSecret, { expiresIn: '7d' });
}

function auth(req: express.Request, res: express.Response, next: express.NextFunction) {
  const header = req.header('authorization');
  if (!header?.startsWith('Bearer ')) return res.status(401).json({ error: 'Authentication required' });
  try { (req as any).user = jwt.verify(header.slice(7), signingSecret); next(); } catch { return res.status(401).json({ error: 'Invalid or expired token' }); }
}

function optionalAuth(req: express.Request, _res: express.Response, next: express.NextFunction) {
  const header = req.header('authorization');
  if (!header?.startsWith('Bearer ')) return next();
  try { (req as any).user = jwt.verify(header.slice(7), signingSecret); } catch { return next(); }
  next();
}

function adminAuth(req: express.Request, res: express.Response, next: express.NextFunction) {
  if ((req as any).user?.role !== 'ADMIN') return res.status(403).json({ error: 'Admin access required' });
  next();
}

async function resolveCoupon(code: string | undefined, subtotal: number, userId?: string) {
  if (!code?.trim()) return { code: null, discountAmount: 0 };
  const normalizedCode = code.trim().toUpperCase();
  const coupon = await prisma.coupon.findUnique({ where: { code: normalizedCode } });
  if (!coupon || !coupon.active) throw new Error('Coupon is not available');
  if (coupon.ownerId && coupon.ownerId !== userId) throw new Error('This coupon belongs to another account');
  if (coupon.expiresAt && coupon.expiresAt.getTime() <= Date.now()) throw new Error('Coupon has expired');
  if (coupon.usageLimit !== null && coupon.usedCount >= coupon.usageLimit) throw new Error('Coupon usage limit reached');
  if (subtotal < coupon.minOrder) throw new Error(`Minimum order for this coupon is ${coupon.minOrder}`);
  const discountAmount = coupon.type === 'FIXED' ? Math.min(coupon.value, subtotal) : Math.min(Math.floor(subtotal * coupon.value / 100), subtotal);
  return { code: coupon.code, discountAmount };
}

async function awardLoyaltyForDeliveredOrder(orderId: string) {
  const order = await prisma.order.findUnique({ where: { id: orderId } });
  if (!order?.userId) return;
  const config = await prisma.loyaltyConfig.findUnique({ where: { id: 'default' } });
  if (!config || config.pointsPerUnit <= 0) return;
  const points = Math.floor(order.total / config.pointsPerUnit);
  if (points <= 0) return;
  const account = await prisma.loyaltyAccount.upsert({
    where: { userId: order.userId },
    create: { userId: order.userId },
    update: {},
  });
  const existing = await prisma.loyaltyTransaction.findUnique({ where: { orderId } });
  if (existing) return;
  await prisma.$transaction([
    prisma.loyaltyTransaction.create({ data: { accountId: account.id, orderId, points, type: 'EARNED', note: `Order ${order.orderNo}` } }),
    prisma.loyaltyAccount.update({ where: { id: account.id }, data: { balance: { increment: points }, lifetimeEarned: { increment: points } } }),
  ]);
}

app.get('/api/health', (_req, res) => res.json({ ok: true, service: 'choco-delight-api' }));

app.get('/api/catalog', async (_req, res, next) => {
  try {
    const [categories, products] = await Promise.all([
      prisma.category.findMany({ orderBy: { name: 'asc' } }),
      prisma.product.findMany({ where: { active: true }, include: { category: true, maker: true }, orderBy: { createdAt: 'asc' } }),
    ]);
    res.json({ categories, products });
  } catch (error) { next(error); }
});

app.get('/api/checkout/config', async (_req, res, next) => {
  try {
    const config = await prisma.deliveryConfig.findUnique({ where: { id: 'default' } });
    if (!config || !config.cashOnDeliveryEnabled) return res.status(503).json({ error: 'Checkout is not currently available' });
    res.json({ deliveryFee: config.deliveryFee, freeDeliveryThreshold: config.freeDeliveryThreshold, paymentMethods: [{ id: 'CASH_ON_DELIVERY', label: 'Cash on delivery' }] });
  } catch (error) { next(error); }
});

app.get('/api/products/:slug', async (req, res, next) => {
  try {
    const product = await prisma.product.findUnique({ where: { slug: req.params.slug }, include: { category: true, maker: true } });
    if (!product) return res.status(404).json({ error: 'Product not found' });
    res.json(product);
  } catch (error) { next(error); }
});

app.get('/api/makers', async (_req, res, next) => {
  try {
    const makers = await prisma.maker.findMany({ include: { products: { where: { active: true }, include: { category: true }, orderBy: { createdAt: 'asc' } } }, orderBy: { name: 'asc' } });
    res.json(makers);
  } catch (error) { next(error); }
});

app.get('/api/makers/:slug', async (req, res, next) => {
  try {
    const maker = await prisma.maker.findUnique({ where: { slug: req.params.slug }, include: { products: { where: { active: true }, include: { category: true }, orderBy: { createdAt: 'asc' } } } });
    if (!maker) return res.status(404).json({ error: 'Maker not found' });
    res.json(maker);
  } catch (error) { next(error); }
});

app.get('/api/admin/dashboard', auth, adminAuth, async (_req, res, next) => {
  try {
    const [totalProducts, ordersToday, revenue, products] = await Promise.all([
      prisma.product.count({ where: { active: true } }),
      prisma.order.count({ where: { createdAt: { gte: new Date(new Date().setHours(0, 0, 0, 0)) } } }),
      prisma.order.aggregate({ _sum: { total: true } }),
      prisma.product.findMany({ where: { active: true }, include: { category: true }, orderBy: { updatedAt: 'desc' }, take: 10 }),
    ]);
    res.json({ metrics: { totalProducts, ordersToday, revenue: revenue._sum.total || 0 }, products });
  } catch (error) { next(error); }
});

app.get('/api/admin/customers', auth, adminAuth, async (_req, res, next) => {
  try {
    const users = await prisma.user.findMany({
      where: { role: 'CUSTOMER' },
      select: { id: true, name: true, email: true, createdAt: true, orders: { select: { total: true } } },
      orderBy: { createdAt: 'desc' },
    });
    res.json(users.map(({ orders, ...user }) => ({ ...user, ordersCount: orders.length, totalSpent: orders.reduce((sum, order) => sum + order.total, 0) })));
  } catch (error) { next(error); }
});

app.get('/api/admin/coupons', auth, adminAuth, async (_req, res, next) => {
  try { res.json(await prisma.coupon.findMany({ orderBy: { createdAt: 'desc' } })); } catch (error) { next(error); }
});

app.post('/api/admin/coupons', auth, adminAuth, async (req, res, next) => {
  try {
    const input = z.object({ code: z.string().min(2).max(32), type: z.enum(['PERCENTAGE', 'FIXED']), value: z.number().int().positive(), minOrder: z.number().int().nonnegative().default(0), expiresAt: z.string().datetime().nullable().optional(), usageLimit: z.number().int().positive().nullable().optional(), active: z.boolean().default(true) }).parse(req.body);
    const coupon = await prisma.coupon.create({ data: { ...input, code: input.code.trim().toUpperCase(), expiresAt: input.expiresAt ? new Date(input.expiresAt) : null, usageLimit: input.usageLimit ?? null } });
    res.status(201).json(coupon);
  } catch (error: any) { if (error?.code === 'P2002') return res.status(409).json({ error: 'Coupon code already exists' }); next(error); }
});

app.patch('/api/admin/coupons/:id', auth, adminAuth, async (req, res, next) => {
  try {
    const input = z.object({ active: z.boolean().optional(), value: z.number().int().positive().optional(), minOrder: z.number().int().nonnegative().optional(), expiresAt: z.string().datetime().nullable().optional(), usageLimit: z.number().int().positive().nullable().optional() }).parse(req.body);
    const coupon = await prisma.coupon.update({ where: { id: String(req.params.id) }, data: { ...input, expiresAt: input.expiresAt === undefined ? undefined : input.expiresAt ? new Date(input.expiresAt) : null } });
    res.json(coupon);
  } catch (error: any) { if (error?.code === 'P2025') return res.status(404).json({ error: 'Coupon not found' }); next(error); }
});

app.post('/api/checkout/coupon', async (req, res, next) => {
  try {
    const input = z.object({ code: z.string().min(2), subtotal: z.number().int().nonnegative() }).parse(req.body);
    res.json(await resolveCoupon(input.code, input.subtotal));
  } catch (error: any) { if (error instanceof z.ZodError) return next(error); res.status(400).json({ error: error.message || 'Coupon is not available' }); }
});

app.get('/api/admin/loyalty-config', auth, adminAuth, async (_req, res, next) => {
  try {
    const config = await prisma.loyaltyConfig.findUnique({ where: { id: 'default' } });
    if (!config) return res.status(404).json({ error: 'Loyalty configuration not found' });
    res.json(config);
  } catch (error) { next(error); }
});

app.patch('/api/admin/loyalty-config', auth, adminAuth, async (req, res, next) => {
  try {
    const input = z.object({ pointsPerUnit: z.number().int().positive(), rewardThreshold: z.number().int().positive(), rewardLabel: z.string().min(1).max(80), rewardDiscountPercent: z.number().int().min(1).max(100), freeDeliveryEnabled: z.boolean(), memberOffersLabel: z.string().min(1).max(80) }).parse(req.body);
    const config = await prisma.loyaltyConfig.update({ where: { id: 'default' }, data: input });
    res.json(config);
  } catch (error) { next(error); }
});

app.get('/api/admin/products', auth, adminAuth, async (_req, res, next) => {
  try {
    res.json(await prisma.product.findMany({ include: { category: true, maker: true }, orderBy: { updatedAt: 'desc' } }));
  } catch (error) { next(error); }
});

app.patch('/api/admin/products/:id', auth, adminAuth, async (req, res, next) => {
  try {
    const input = z.object({ moq: z.number().int().positive().optional(), active: z.boolean().optional(), price: z.number().int().nonnegative().optional() }).refine((value) => Object.keys(value).length > 0).parse(req.body);
    const product = await prisma.product.update({ where: { id: String(req.params.id) }, data: input, include: { category: true, maker: true } });
    res.json(product);
  } catch (error: any) {
    if (error?.code === 'P2025') return res.status(404).json({ error: 'Product not found' });
    next(error);
  }
});

app.get('/api/admin/orders', auth, adminAuth, async (_req, res, next) => {
  try {
    const orders = await prisma.order.findMany({
      include: { user: { select: { name: true, email: true } }, items: { include: { product: true } } },
      orderBy: { createdAt: 'desc' },
    });
    res.json(orders);
  } catch (error) { next(error); }
});

app.patch('/api/admin/orders/:id/status', auth, adminAuth, async (req, res, next) => {
  try {
    const input = z.object({ status: z.enum(['PENDING', 'CONFIRMED', 'PREPARING', 'SHIPPED', 'DELIVERED', 'CANCELLED']) }).parse(req.body);
    const orderId = String(req.params.id);
    const order = await prisma.order.update({
      where: { id: orderId },
      data: { status: input.status },
      include: { user: { select: { name: true, email: true } }, items: { include: { product: true } } },
    });
    if (input.status === 'DELIVERED') await awardLoyaltyForDeliveredOrder(orderId);
    res.json(order);
  } catch (error: any) {
    if (error?.code === 'P2025') return res.status(404).json({ error: 'Order not found' });
    next(error);
  }
});

app.get('/api/admin/delivery-policy', auth, adminAuth, async (_req, res, next) => {
  try {
    const policy = await prisma.deliveryConfig.findUnique({ where: { id: 'default' } });
    if (!policy) return res.status(404).json({ error: 'Delivery policy not found' });
    res.json(policy);
  } catch (error) { next(error); }
});

app.patch('/api/admin/delivery-policy', auth, adminAuth, async (req, res, next) => {
  try {
    const input = z.object({ deliveryFee: z.number().int().nonnegative(), freeDeliveryThreshold: z.number().int().nonnegative().nullable(), cashOnDeliveryEnabled: z.boolean() }).parse(req.body);
    const policy = await prisma.deliveryConfig.update({ where: { id: 'default' }, data: input });
    res.json(policy);
  } catch (error) { next(error); }
});

app.post('/api/auth/register', async (req, res, next) => {
  try {
    const input = z.object({ name: z.string().min(2), email: z.string().email(), password: z.string().min(8) }).parse(req.body);
    const passwordHash = await bcrypt.hash(input.password, 10);
    const user = await prisma.user.create({ data: { name: input.name, email: input.email, passwordHash }, select: { id: true, name: true, email: true, role: true } });
    res.status(201).json({ user, token: signUser(user) });
  } catch (error: any) { if (error?.code === 'P2002') return res.status(409).json({ error: 'Email already exists' }); next(error); }
});

app.post('/api/auth/login', async (req, res, next) => {
  try {
    const input = z.object({ email: z.string().email(), password: z.string() }).parse(req.body);
    const user = await prisma.user.findUnique({ where: { email: input.email } });
    if (!user || !(await bcrypt.compare(input.password, user.passwordHash))) return res.status(401).json({ error: 'Invalid credentials' });
    const safeUser = { id: user.id, name: user.name, email: user.email, role: user.role };
    res.json({ user: safeUser, token: signUser(safeUser) });
  } catch (error) { next(error); }
});

app.get('/api/me/preferences', auth, async (req, res, next) => {
  try {
    const user = await prisma.user.findUnique({ where: { id: (req as any).user.sub }, select: { language: true, theme: true, notifications: true } });
    if (!user) return res.status(404).json({ error: 'User not found' });
    res.json(user);
  } catch (error) { next(error); }
});

app.patch('/api/me/preferences', auth, async (req, res, next) => {
  try {
    const input = z.object({ language: z.enum(['en', 'ar']).optional(), theme: z.enum(['light', 'dark']).optional(), notifications: z.boolean().optional() }).refine((value) => Object.keys(value).length > 0).parse(req.body);
    const user = await prisma.user.update({ where: { id: (req as any).user.sub }, data: input, select: { language: true, theme: true, notifications: true } });
    res.json(user);
  } catch (error) { next(error); }
});

app.get('/api/me/addresses', auth, async (req, res, next) => {
  try {
    const addresses = await prisma.address.findMany({ where: { userId: (req as any).user.sub }, orderBy: { updatedAt: 'desc' } });
    res.json(addresses);
  } catch (error) { next(error); }
});

app.put('/api/me/addresses/:label', auth, async (req, res, next) => {
  try {
    const label = z.string().min(1).max(32).parse(req.params.label);
    const input = z.object({ city: z.string().min(1), street: z.string().min(1), building: z.string().optional(), details: z.string().optional() }).parse(req.body);
    const address = await prisma.address.upsert({ where: { userId_label: { userId: (req as any).user.sub, label } }, create: { userId: (req as any).user.sub, label, ...input }, update: input });
    res.json(address);
  } catch (error) { next(error); }
});

app.get('/api/me/loyalty', auth, async (req, res, next) => {
  try {
    const [summary, account, config] = await Promise.all([
      prisma.order.aggregate({ where: { userId: (req as any).user.sub, status: 'DELIVERED' }, _sum: { total: true } }),
      prisma.loyaltyAccount.findUnique({ where: { userId: (req as any).user.sub } }),
      prisma.loyaltyConfig.findUnique({ where: { id: 'default' } }),
    ]);
    if (!config) return res.status(503).json({ error: 'Loyalty program is not configured' });
    const totalSpent = summary._sum.total || 0;
    const points = account?.balance || 0;
    res.json({ totalSpent, points, target: config.rewardThreshold, pointsPerUnit: config.pointsPerUnit, rewardLabel: config.rewardLabel, rewardDiscountPercent: config.rewardDiscountPercent, freeDeliveryEnabled: config.freeDeliveryEnabled, memberOffersLabel: config.memberOffersLabel });
  } catch (error) { next(error); }
});

app.get('/api/me/favorites', auth, async (req, res, next) => {
  try {
    const favorites = await prisma.favorite.findMany({
      where: { userId: (req as any).user.sub },
      include: { product: { include: { category: true, maker: true } } },
      orderBy: { createdAt: 'desc' },
    });
    res.json(favorites.map((favorite) => favorite.product));
  } catch (error) { next(error); }
});

app.post('/api/me/favorites', auth, async (req, res, next) => {
  try {
    const input = z.object({ productId: z.string().min(1) }).parse(req.body);
    const product = await prisma.product.findFirst({ where: { OR: [{ id: input.productId }, { slug: input.productId }] } });
    if (!product) return res.status(404).json({ error: 'Product not found' });
    const favorite = await prisma.favorite.upsert({
      where: { userId_productId: { userId: (req as any).user.sub, productId: product.id } },
      create: { userId: (req as any).user.sub, productId: product.id },
      update: {},
    });
    res.status(201).json(favorite);
  } catch (error) { next(error); }
});

app.delete('/api/me/favorites/:productId', auth, async (req, res, next) => {
  try {
    await prisma.favorite.deleteMany({ where: { userId: (req as any).user.sub, productId: String(req.params.productId) } });
    res.status(204).send();
  } catch (error) { next(error); }
});

app.post('/api/me/loyalty/redeem', auth, async (req, res, next) => {
  try {
    const userId = (req as any).user.sub as string;
    const config = await prisma.loyaltyConfig.findUnique({ where: { id: 'default' } });
    if (!config) return res.status(503).json({ error: 'Loyalty program is not configured' });
    const account = await prisma.loyaltyAccount.findUnique({ where: { userId } });
    if (!account || account.balance < config.rewardThreshold) return res.status(400).json({ error: `You need ${config.rewardThreshold} points to redeem a reward` });
    const code = `LOYALTY-${Date.now().toString(36).toUpperCase()}`;
    const coupon = await prisma.$transaction(async (tx) => {
      const created = await tx.coupon.create({ data: { code, type: 'PERCENTAGE', value: config.rewardDiscountPercent, ownerId: userId, active: true } });
      await tx.loyaltyTransaction.create({ data: { accountId: account.id, points: -config.rewardThreshold, type: 'REDEEMED', note: `Coupon ${code}` } });
      await tx.loyaltyAccount.update({ where: { id: account.id }, data: { balance: { decrement: config.rewardThreshold }, lifetimeRedeemed: { increment: config.rewardThreshold } } });
      return created;
    });
    res.status(201).json({ code: coupon.code, discountPercent: coupon.value, remainingPoints: account.balance - config.rewardThreshold });
  } catch (error) { next(error); }
});

app.get('/api/orders', auth, async (req, res, next) => {
  try { const orders = await prisma.order.findMany({ where: { userId: (req as any).user.sub }, include: { items: { include: { product: true } } }, orderBy: { createdAt: 'desc' } }); res.json(orders); } catch (error) { next(error); }
});

app.post('/api/orders', optionalAuth, async (req, res, next) => {
  try {
    const input = z.object({ address: z.string().min(5), paymentMethod: z.enum(['CASH_ON_DELIVERY']).default('CASH_ON_DELIVERY'), couponCode: z.string().trim().max(32).optional(), items: z.array(z.object({ productId: z.string(), quantity: z.number().int().positive() })).min(1) }).parse(req.body);
    const deliveryConfig = await prisma.deliveryConfig.findUnique({ where: { id: 'default' } });
    if (!deliveryConfig || !deliveryConfig.cashOnDeliveryEnabled) return res.status(503).json({ error: 'Checkout is not currently available' });
    const productKeys = input.items.map((item) => item.productId);
    const products = await prisma.product.findMany({ where: { active: true, OR: [{ id: { in: productKeys } }, { slug: { in: productKeys } }] } });
    const byKey = new Map(products.flatMap((product) => [[product.id, product], [product.slug, product]]));
    const lineItems = input.items.map((item) => ({ ...item, product: byKey.get(item.productId) })).filter((item) => item.product);
    if (lineItems.length !== input.items.length) return res.status(400).json({ error: 'One or more products are unavailable' });
    const belowMinimum = lineItems.find((item) => item.quantity < item.product!.moq);
    if (belowMinimum) return res.status(400).json({ error: `Minimum quantity for ${belowMinimum.product!.title} is ${belowMinimum.product!.moq}` });
    const subtotal = lineItems.reduce((sum, item) => sum + item.product!.price * item.quantity, 0);
    const appliedCoupon = await resolveCoupon(input.couponCode, subtotal, (req as any).user?.sub);
    const discountedSubtotal = subtotal - appliedCoupon.discountAmount;
    const deliveryFee = deliveryConfig.freeDeliveryThreshold !== null && discountedSubtotal >= deliveryConfig.freeDeliveryThreshold ? 0 : deliveryConfig.deliveryFee;
    const order = await prisma.order.create({ data: { orderNo: `CD-${Date.now().toString().slice(-6)}`, userId: (req as any).user?.sub ?? null, address: input.address, paymentMethod: input.paymentMethod, discountCode: appliedCoupon.code, discountAmount: appliedCoupon.discountAmount, deliveryFee, total: discountedSubtotal + deliveryFee, items: { create: lineItems.map((item) => ({ productId: item.product!.id, quantity: item.quantity, unitPrice: item.product!.price })) } }, include: { items: { include: { product: true } } } });
    if (appliedCoupon.code) await prisma.coupon.update({ where: { code: appliedCoupon.code }, data: { usedCount: { increment: 1 } } });
    res.status(201).json(order);
  } catch (error) { next(error); }
});

app.use((error: any, _req: express.Request, res: express.Response, _next: express.NextFunction) => {
  if (error instanceof z.ZodError) return res.status(400).json({ error: 'Invalid request data', details: error.flatten().fieldErrors });
  console.error(error);
  res.status(500).json({ error: 'Internal server error' });
});

if (process.env.NODE_ENV !== 'test') {
  app.listen(port, () => console.log(`Choco Delight API listening on http://127.0.0.1:${port}`));
}
