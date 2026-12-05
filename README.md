# Data Digger

Data Digger is a small interactive e-commerce database project. The web interface lets you view four related tables, add and update records, safely delete eligible records, and run the report queries from the assignment.

## Run it on Windows

1. Install Python 3 if it is not already installed.
2. Double-click `run.bat`.
3. A browser opens at `http://127.0.0.1:8765`. Keep the console window open while using the app; press Ctrl+C in it to stop the server.

Or start it from PowerShell:

```powershell
cd data-digger
python app.py
```

The app uses Python's built-in SQLite library, so it needs no MySQL server or extra packages. It creates `data_digger.sqlite3` next to `app.py` on first run and keeps edits there. Remove that database file to reset to the original sample data.

## What is included

- `Customers`, `Orders`, `Products`, and `OrderDetails` tables with primary and foreign keys.
- Five sample customers, products, and orders plus linked order detail lines.
- An interactive browser UI with record management forms and live tables.
- Reports for customer name search, orders in the last 30 days, order amount min/max/average, price sorting and filtering, product price min/max, total revenue, top three products by units, product line sales count, and order detail lookup.
- `data_digger.sql`, a MySQL 8.0 version of the database schema, seed data, and assignment queries.

## Assumptions

- The UI uses SQLite for zero-configuration local running; the `.sql` file provides the MySQL version because the brief names MySQL.
- Prices and amounts are in Indian rupees. Monetary values are stored with two decimal places in the SQL project.
- `Orders.TotalAmount` is stored as an order total. `OrderDetails.SubTotal` is quantity times the product price at the time represented by the sample line.
- “Last 30 days” is relative to the current local time.
- Top products are ranked by units ordered; ties are resolved by product ID. Sales count is the number of order detail rows, while the top products report sums quantities.
- Customers with orders cannot be deleted; products referenced in sales history cannot be deleted. Orders can be deleted and their detail lines are removed with them.
- The brief doesn't specify tax, shipping, discounts, payments, or inventory deduction, so those are outside this version's scope.

## Files

- `app.py`: local server, SQLite schema, sample data, and CRUD API.
- `index.html`: interactive user interface.
- `run.bat`: Windows launcher.
- `data_digger.sql`: MySQL schema and assignment query reference.
