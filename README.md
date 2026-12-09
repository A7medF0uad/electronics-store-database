# Electronics Store Database

A normalized **MySQL 8** database for an electronics retail chain. It covers branches, staff, customers with loyalty cards, products and suppliers, per-branch stock, orders and payments, and repair tickets.

The design enforces its own business rules with constraints, triggers, and a transactional stored procedure, and it ships with sample data and integrity tests that prove the rules reject bad data.

> Course project: Introduction to Databases, Faculty of Computers and Data Science, Alexandria University (Fall 2026).

## What's inside

- **13 tables** in InnoDB with primary keys, foreign keys, and `CHECK` constraints
- **7 triggers** and **1 stored procedure** for rules that column constraints cannot express
- **Sample data:** 48 orders (Jun to Dec 2026), 12 repair tickets, and edge cases on purpose (empty optional values, customers with no orders, products never sold, a branch with no stock)
- **11 integrity tests**, each one a statement that must be rejected

## Schema

<img src="docs/schema-diagram.png" alt="Database Schema" width="1200">

[Schema diagram](docs/schema-diagram.png)

### Relationship types

| Type | Where |
|------|-------|
| 1:1 | `customers` to `loyalty_cards` |
| 1:N | branches to employees, categories to products, customers to orders, orders to payments, and more |
| M:N | `products` to `suppliers` (`product_suppliers`), `products` to `branches` (`branch_stock`), `orders` to `products` (`order_items`) |
| Self-reference | `employees.manager_id` points to `employees.employee_id` |

## Business rules

| # | Rule | Enforced by |
|---|------|-------------|
| 1 | Salaries, prices, supply prices, unit prices, and payment amounts must be positive | `CHECK` |
| 2 | Warranty is between 0 and 12 months | `CHECK` |
| 3 | Stock quantity and loyalty points can never be negative | `CHECK` |
| 4 | An order item must have a quantity above zero | `CHECK` |
| 5 | Each customer has at most one loyalty card, and card numbers are unique | `UNIQUE` |
| 6 | Emails are unique for employees, customers, and suppliers | `UNIQUE` |
| 7 | Roles, order status, ticket status, and payment methods come from fixed lists | `ENUM` |
| 8 | A repair cannot be completed before it was received | table-level `CHECK` |
| 9 | An employee cannot be their own manager | trigger |
| 10 | Orders are handled only by a cashier who works at the order's branch | trigger |
| 11 | Repair tickets go only to technicians | trigger |
| 12 | A cancelled order cannot be paid, and payments cannot exceed the order total | trigger |
| 13 | An item can only be sold if the branch has enough stock, and the whole sale rolls back otherwise | stored procedure with a transaction |
| 14 | A product appears once per supplier, once per branch, and once per order | composite primary keys |

## Delete and update decisions

All foreign keys use `ON UPDATE CASCADE`, so changing a key value never leaves orphans. On delete:

| Relationship | On delete | Why |
|--------------|-----------|-----|
| Employee to manager | `SET NULL` | Removing a manager should not delete their staff |
| Employee to branch | `RESTRICT` | A branch with staff cannot disappear |
| Loyalty card to customer | `CASCADE` | A card has no meaning without its customer |
| Product to category | `RESTRICT` | Keep catalog integrity |
| `product_suppliers`, `branch_stock` to their parents | `CASCADE` | Link rows are meaningless without the parent |
| Order to customer, cashier, branch | `RESTRICT` | Sales history must survive |
| Order item to order | `CASCADE` | Items belong to their order |
| Order item to product | `RESTRICT` | A sold product cannot be removed |
| Payment to order | `RESTRICT` | Financial records are kept |
| Repair ticket to customer, product, technician | `RESTRICT` | Repair history is kept |

## Getting started

Requirements: **MySQL 8.0.16 or newer** (needed for enforced `CHECK` constraints) with the InnoDB engine.

```bash
mysql -u root -p < electronics-store-database.sql
```

You can also open the script in MySQL Workbench and run it. It drops and recreates `electronicsDB` from scratch, builds the tables, triggers, and procedure, loads the sample data, and prints a row count per table.

### Sample data

| Table | Rows | Table | Rows |
|-------|------|-------|------|
| branches | 5 | orders | 48 |
| categories | 10 | order_items | 70 |
| suppliers | 10 | payments | 39 |
| employees | 16 | product_suppliers | 39 |
| customers | 15 | branch_stock | 48 |
| loyalty_cards | 9 | repair_tickets | 12 |
| products | 31 | | |

## Placing a sale safely

The stored procedure checks stock inside a transaction, adds the item at the current product price, and lowers the branch stock. If anything fails, it rolls everything back.

```sql
-- adds 1 unit of product 10 to pending order 44 and lowers that branch's stock by 1
CALL add_order_item(44, 10, 1);
```

It rejects unknown orders, orders that are not `pending`, and quantities above the branch's stock.

## Integrity tests

The last section of the script contains 11 tests. Each one must be **rejected**, and each shows the data before the attempt. Because a script run stops at the first error, run them one at a time.

| Test | What it tries | Rejected by |
|------|---------------|-------------|
| 1 | Set stock to -5 | `CHECK` |
| 2 | Make employee 6 their own manager | trigger |
| 3 | Finish a repair before it was received | table-level `CHECK` |
| 4 | Reuse an existing customer email | `UNIQUE` |
| 5 | Give customer 1 a second loyalty card | `UNIQUE` |
| 6 | Add a nonexistent product to an order | foreign key |
| 7 | Assign a repair to a cashier | trigger |
| 8 | Let a technician handle an order | trigger |
| 9 | Let a cashier sell at another branch | trigger |
| 10 | Overpay an order that is already paid | trigger |
| 11 | Sell 999 units of a product with 15 in stock | procedure and rollback |

## Repository structure

```
.
├── electronics.sql             # schema, triggers, procedure, sample data, integrity tests
├── README.md
├── TODO: operations.sql        # everyday operations as transactions (if kept in a separate file)
├── TODO: reports.sql           # manager reports (if kept in a separate file)
└── docs/schema-diagram.png     # schema diagram and the PDF report
```

## Tech

MySQL 8 (InnoDB, `utf8mb4`), plain SQL, triggers, and stored procedures.