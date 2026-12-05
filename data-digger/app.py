"""A small, self-contained Data Digger web app using Python's built-in SQLite."""

from __future__ import annotations

import json
import sqlite3
from datetime import datetime, timedelta
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parent
DB_PATH = ROOT / "data_digger.sqlite3"


def connect() -> sqlite3.Connection:
    db = sqlite3.connect(DB_PATH)
    db.row_factory = sqlite3.Row
    db.execute("PRAGMA foreign_keys = ON")
    return db


def initialize(reset: bool = False) -> None:
    if reset and DB_PATH.exists():
        DB_PATH.unlink()
    db = connect()
    db.executescript("""
        CREATE TABLE IF NOT EXISTS Customers (
            CustomerID INTEGER PRIMARY KEY AUTOINCREMENT,
            Name TEXT NOT NULL,
            Email TEXT NOT NULL UNIQUE,
            Address TEXT NOT NULL
        );
        CREATE TABLE IF NOT EXISTS Products (
            ProductID INTEGER PRIMARY KEY AUTOINCREMENT,
            ProductName TEXT NOT NULL,
            Price NUMERIC NOT NULL CHECK (Price >= 0),
            Stock INTEGER NOT NULL DEFAULT 0 CHECK (Stock >= 0)
        );
        CREATE TABLE IF NOT EXISTS Orders (
            OrderID INTEGER PRIMARY KEY AUTOINCREMENT,
            CustomerID INTEGER NOT NULL REFERENCES Customers(CustomerID) ON DELETE RESTRICT,
            OrderDate TEXT NOT NULL,
            TotalAmount NUMERIC NOT NULL CHECK (TotalAmount >= 0)
        );
        CREATE TABLE IF NOT EXISTS OrderDetails (
            OrderDetailID INTEGER PRIMARY KEY AUTOINCREMENT,
            OrderID INTEGER NOT NULL REFERENCES Orders(OrderID) ON DELETE CASCADE,
            ProductID INTEGER NOT NULL REFERENCES Products(ProductID) ON DELETE RESTRICT,
            Quantity INTEGER NOT NULL CHECK (Quantity > 0),
            SubTotal NUMERIC NOT NULL CHECK (SubTotal >= 0)
        );
    """)
    if db.execute("SELECT COUNT(*) FROM Customers").fetchone()[0] == 0:
        customers = [
            ("Alice", "alice@example.com", "12 Lake Road, Pune"),
            ("Rahul Sharma", "rahul@example.com", "44 Park Street, Kolkata"),
            ("Maya Patel", "maya@example.com", "8 Green Avenue, Ahmedabad"),
            ("Aarav Singh", "aarav@example.com", "21 Hill View, Jaipur"),
            ("Noah Thomas", "noah@example.com", "5 River Lane, Kochi"),
        ]
        db.executemany("INSERT INTO Customers(Name,Email,Address) VALUES(?,?,?)", customers)
        products = [
            ("Wireless Mouse", 799, 35), ("Mechanical Keyboard", 2499, 12),
            ("USB-C Hub", 1499, 20), ("Laptop Stand", 1199, 0), ("Notebook", 199, 80),
        ]
        db.executemany("INSERT INTO Products(ProductName,Price,Stock) VALUES(?,?,?)", products)
        now = datetime.now().replace(microsecond=0)
        orders = [(1, 2, 1598), (2, 8, 2499), (3, 18, 2697), (1, 45, 1199), (4, 1, 1698)]
        for cid, days, amount in orders:
            db.execute("INSERT INTO Orders(CustomerID,OrderDate,TotalAmount) VALUES(?,?,?)",
                       (cid, (now - timedelta(days=days)).isoformat(sep=" "), amount))
        details = [(1,1,2,1598),(2,2,1,2499),(3,3,1,1499),(3,1,1,799),
                   (3,5,2,398),(4,4,1,1199),(5,1,1,799),(5,3,1,899)]
        db.executemany("INSERT INTO OrderDetails(OrderID,ProductID,Quantity,SubTotal) VALUES(?,?,?,?)", details)
    db.commit()
    db.close()


def query_data():
    db = connect()
    try:
        names = ["Customers", "Orders", "Products", "OrderDetails"]
        return {name: [dict(r) for r in db.execute(f"SELECT * FROM {name} ORDER BY 1")] for name in names}
    finally:
        db.close()


class Handler(BaseHTTPRequestHandler):
    def send_json(self, data, status=200):
        body = json.dumps(data, default=str).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if urlparse(self.path).path == "/api/data":
            return self.send_json(query_data())
        if urlparse(self.path).path != "/":
            self.send_error(404)
            return
        body = (ROOT / "index.html").read_bytes()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        try:
            payload = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))))
            result = self.action(payload)
            return self.send_json({"ok": True, "result": result})
        except (ValueError, sqlite3.Error, KeyError) as exc:
            return self.send_json({"ok": False, "error": str(exc)}, 400)

    def action(self, p):
        db = connect()
        try:
            a = p.get("action")
            if a == "add_customer":
                cur = db.execute("INSERT INTO Customers(Name,Email,Address) VALUES(?,?,?)", (p["name"].strip(), p["email"].strip(), p["address"].strip()))
            elif a == "update_address":
                cur = db.execute("UPDATE Customers SET Address=? WHERE CustomerID=?", (p["address"].strip(), p["id"]))
            elif a == "delete_customer":
                cur = db.execute("DELETE FROM Customers WHERE CustomerID=?", (p["id"],))
            elif a == "add_product":
                cur = db.execute("INSERT INTO Products(ProductName,Price,Stock) VALUES(?,?,?)", (p["name"].strip(), float(p["price"]), int(p["stock"])))
            elif a == "update_price":
                cur = db.execute("UPDATE Products SET Price=? WHERE ProductID=?", (float(p["price"]), p["id"]))
            elif a == "delete_oos":
                cur = db.execute("DELETE FROM Products WHERE ProductID=? AND Stock=0", (p["id"],))
            elif a == "add_order":
                cur = db.execute("INSERT INTO Orders(CustomerID,OrderDate,TotalAmount) VALUES(?,?,?)", (p["customer_id"], datetime.now().isoformat(sep=" ", timespec="seconds"), float(p["amount"])))
            elif a == "update_order":
                cur = db.execute("UPDATE Orders SET TotalAmount=? WHERE OrderID=?", (float(p["amount"]), p["id"]))
            elif a == "delete_order":
                cur = db.execute("DELETE FROM Orders WHERE OrderID=?", (p["id"],))
            elif a == "add_detail":
                qty, product = int(p["quantity"]), int(p["product_id"])
                row = db.execute("SELECT Price FROM Products WHERE ProductID=?", (product,)).fetchone()
                if row is None: raise ValueError("Product not found")
                subtotal = float(row["Price"]) * qty
                cur = db.execute("INSERT INTO OrderDetails(OrderID,ProductID,Quantity,SubTotal) VALUES(?,?,?,?)", (p["order_id"], product, qty, subtotal))
                db.execute("UPDATE Orders SET TotalAmount=TotalAmount+? WHERE OrderID=?", (subtotal, p["order_id"]))
            else:
                raise ValueError("Unknown action")
            if a.startswith("delete") or a.startswith("update"):
                if cur.rowcount == 0: raise ValueError("No matching record found (or the item does not meet the condition).")
            db.commit()
            return {"id": cur.lastrowid} if a.startswith("add") else {"rows_affected": cur.rowcount}
        finally:
            db.close()

    def log_message(self, fmt, *args):
        print(fmt % args)


if __name__ == "__main__":
    import webbrowser
    from threading import Timer
    initialize()
    server = ThreadingHTTPServer(("127.0.0.1", 8765), Handler)
    print("Data Digger is running at http://127.0.0.1:8765 (Ctrl+C to stop)")
    Timer(0.7, lambda: webbrowser.open("http://127.0.0.1:8765")).start()
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopping Data Digger...")
        server.server_close()
