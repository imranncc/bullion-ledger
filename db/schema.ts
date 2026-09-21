import { sqliteTable, text, integer } from 'drizzle-orm/sqlite-core';
export const portfolios = sqliteTable('portfolios', {
  userId: text('user_id').primaryKey(),
  payload: text('payload').notNull(),
  revision: integer('revision').notNull().default(1),
  updatedAt: text('updated_at').notNull(),
});
export const marketQuotes = sqliteTable('market_quotes', {
  id: text('id').primaryKey(),
  payload: text('payload').notNull(),
});
export const alerts = sqliteTable('alerts', {
  id: text('id').primaryKey(),
  userId: text('user_id').notNull(),
  createdAt: text('created_at').notNull(),
  title: text('title').notNull(),
  body: text('body').notNull(),
  read: integer('read', { mode: 'boolean' }).notNull().default(false),
});
export const deliveries = sqliteTable('deliveries', {
  alertId: text('alert_id').primaryKey().references(() => alerts.id),
  deliveredAt: text('delivered_at').notNull(),
});
export const monitorState = sqliteTable('monitor_state', {
  id: text('id').primaryKey(),
  payload: text('payload').notNull(),
});
