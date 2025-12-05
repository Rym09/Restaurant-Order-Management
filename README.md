# Restaurant Order Management

A Flutter application for managing restaurant orders with Supabase backend.

## Features

- **Menu Management**: Create, update, and delete menu items with categories
- **Table Management**: Manage restaurant tables and their status (available, occupied, reserved)
- **Order Management**: Create orders, add/remove items, and track order status
- **Daily Revenue Summary**: View daily statistics with charts and popular items

## Entities

- **MenuItem**: Restaurant dishes with name, description, price, category, and availability
- **RestaurantTable**: Tables with number, capacity, and status
- **Order**: Customer orders with table assignment, status, and items
- **OrderItem**: Individual items in an order with quantity and notes

## Setup

### 1. Supabase Configuration

1. Create a project on [Supabase](https://supabase.com)
2. Run the SQL script `supabase_setup.sql` in the Supabase SQL Editor
3. Copy your project URL and anon key from Project Settings > API

### 2. Configure the App

Update `lib/main.dart` with your Supabase credentials:

```dart
const String supabaseUrl = 'YOUR_SUPABASE_URL';
const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
```

### 3. Run the App

```bash
flutter pub get
flutter run
```

## Project Structure

```
lib/
├── main.dart                    # App entry point with Supabase init
├── models/
│   ├── menu_item.dart          # MenuItem model
│   ├── restaurant_table.dart   # RestaurantTable model
│   ├── order.dart              # Order model
│   └── order_item.dart         # OrderItem model
├── services/
│   └── supabase_service.dart   # Supabase database operations
└── pages/
    ├── restaurant_home_page.dart   # Home page with dashboard
    ├── menu_items_page.dart        # Menu management
    ├── tables_page.dart            # Table management
    ├── orders_page.dart            # Orders list
    ├── order_detail_page.dart      # Order details
    ├── create_order_page.dart      # New order creation
    └── daily_revenue_page.dart     # Revenue statistics
```

## Technologies

- Flutter 3.x
- Supabase (PostgreSQL database + REST API)
- fl_chart (for revenue charts)
- intl (for date formatting)
