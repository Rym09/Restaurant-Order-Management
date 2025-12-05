-- Supabase SQL Setup for Restaurant Order Management
-- Run this script in your Supabase SQL Editor

-- ==================== TABLES ====================

-- Menu Items Table
CREATE TABLE IF NOT EXISTS menu_items (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    price DECIMAL(10, 2) NOT NULL,
    category VARCHAR(100) NOT NULL,
    is_available BOOLEAN DEFAULT true,
    image_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Restaurant Tables
CREATE TABLE IF NOT EXISTS tables (
    id SERIAL PRIMARY KEY,
    table_number VARCHAR(50) NOT NULL UNIQUE,
    capacity INTEGER NOT NULL DEFAULT 4,
    status VARCHAR(20) NOT NULL DEFAULT 'available',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Orders Table
CREATE TABLE IF NOT EXISTS orders (
    id SERIAL PRIMARY KEY,
    table_id INTEGER NOT NULL REFERENCES tables(id) ON DELETE CASCADE,
    status VARCHAR(20) NOT NULL DEFAULT 'pending',
    total_amount DECIMAL(10, 2) DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    completed_at TIMESTAMP WITH TIME ZONE,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Order Items Table
CREATE TABLE IF NOT EXISTS order_items (
    id SERIAL PRIMARY KEY,
    order_id INTEGER NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    menu_item_id INTEGER NOT NULL REFERENCES menu_items(id) ON DELETE CASCADE,
    quantity INTEGER NOT NULL DEFAULT 1,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ==================== INDEXES ====================

CREATE INDEX IF NOT EXISTS idx_orders_table_id ON orders(table_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(status);
CREATE INDEX IF NOT EXISTS idx_orders_created_at ON orders(created_at);
CREATE INDEX IF NOT EXISTS idx_order_items_order_id ON order_items(order_id);
CREATE INDEX IF NOT EXISTS idx_menu_items_category ON menu_items(category);

-- ==================== ROW LEVEL SECURITY ====================

-- Enable RLS (optional - adjust based on your needs)
ALTER TABLE menu_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE tables ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_items ENABLE ROW LEVEL SECURITY;

-- Create policies for public access (adjust for your authentication needs)
CREATE POLICY "Allow public read access on menu_items" ON menu_items FOR SELECT USING (true);
CREATE POLICY "Allow public write access on menu_items" ON menu_items FOR ALL USING (true);

CREATE POLICY "Allow public read access on tables" ON tables FOR SELECT USING (true);
CREATE POLICY "Allow public write access on tables" ON tables FOR ALL USING (true);

CREATE POLICY "Allow public read access on orders" ON orders FOR SELECT USING (true);
CREATE POLICY "Allow public write access on orders" ON orders FOR ALL USING (true);

CREATE POLICY "Allow public read access on order_items" ON order_items FOR SELECT USING (true);
CREATE POLICY "Allow public write access on order_items" ON order_items FOR ALL USING (true);

-- ==================== SAMPLE DATA ====================

-- Insert sample menu items
INSERT INTO menu_items (name, description, price, category, is_available) VALUES
('Salade César', 'Salade romaine, croûtons, parmesan, sauce César', 12.50, 'Entrées', true),
('Soupe du jour', 'Demandez notre soupe du jour au serveur', 8.00, 'Entrées', true),
('Bruschetta', 'Pain grillé, tomates fraîches, basilic, huile d''olive', 9.50, 'Entrées', true),
('Steak Frites', 'Entrecôte grillée avec frites maison', 24.00, 'Plats', true),
('Poulet Rôti', 'Demi-poulet rôti aux herbes, légumes de saison', 18.50, 'Plats', true),
('Saumon Grillé', 'Filet de saumon, riz basmati, sauce citron', 22.00, 'Plats', true),
('Pâtes Carbonara', 'Spaghetti, lardons, crème, parmesan', 16.00, 'Plats', true),
('Pizza Margherita', 'Tomate, mozzarella, basilic frais', 14.00, 'Pizzas', true),
('Pizza Quatre Fromages', 'Mozzarella, gorgonzola, chèvre, parmesan', 16.00, 'Pizzas', true),
('Tiramisu', 'Tiramisu maison au café', 8.00, 'Desserts', true),
('Crème Brûlée', 'Crème brûlée à la vanille', 7.50, 'Desserts', true),
('Fondant au Chocolat', 'Fondant au chocolat noir, glace vanille', 9.00, 'Desserts', true),
('Eau Minérale', 'Bouteille 50cl', 3.50, 'Boissons', true),
('Coca-Cola', 'Canette 33cl', 3.00, 'Boissons', true),
('Café Expresso', 'Café expresso', 2.50, 'Boissons', true),
('Thé', 'Thé au choix', 3.00, 'Boissons', true);

-- Insert sample tables
INSERT INTO tables (table_number, capacity, status) VALUES
('1', 2, 'available'),
('2', 4, 'available'),
('3', 4, 'available'),
('4', 6, 'available'),
('5', 6, 'available'),
('6', 8, 'available'),
('T1', 2, 'available'),
('T2', 4, 'available');

-- ==================== FUNCTIONS ====================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Triggers for updated_at
CREATE TRIGGER update_menu_items_updated_at BEFORE UPDATE ON menu_items
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_tables_updated_at BEFORE UPDATE ON tables
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_orders_updated_at BEFORE UPDATE ON orders
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
