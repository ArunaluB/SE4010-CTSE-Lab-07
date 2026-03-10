const express = require("express");
const cors = require("cors");

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(express.json());

// Health check endpoint
app.get("/health", (req, res) => {
  res.status(200).json({
    status: "ok",
    service: "gateway",
    timestamp: new Date().toISOString(),
  });
});

// Root endpoint
app.get("/", (req, res) => {
  res.status(200).json({
    message: "Welcome to the Gateway Service",
    version: "1.0.0",
    endpoints: {
      health: "/health",
      api: "/api",
      info: "/info",
    },
  });
});

// API endpoint
app.get("/api", (req, res) => {
  res.status(200).json({
    message: "Gateway API is running",
    availableRoutes: ["/api/products", "/api/orders", "/api/users"],
  });
});

// Sample products endpoint
app.get("/api/products", (req, res) => {
  res.status(200).json([
    { id: 1, name: "Laptop", price: 999.99, category: "Electronics" },
    { id: 2, name: "Headphones", price: 49.99, category: "Electronics" },
    { id: 3, name: "Backpack", price: 79.99, category: "Accessories" },
  ]);
});

// Sample orders endpoint
app.get("/api/orders", (req, res) => {
  res.status(200).json([
    { id: 101, product: "Laptop", quantity: 1, status: "shipped" },
    { id: 102, product: "Headphones", quantity: 2, status: "processing" },
  ]);
});

// Sample users endpoint
app.get("/api/users", (req, res) => {
  res.status(200).json([
    { id: 1, name: "Alice", role: "admin" },
    { id: 2, name: "Bob", role: "user" },
  ]);
});

// Info endpoint
app.get("/info", (req, res) => {
  res.status(200).json({
    service: "gateway",
    version: "1.0.0",
    environment: process.env.NODE_ENV || "development",
    uptime: process.uptime(),
  });
});

app.listen(PORT, () => {
  console.log(`Gateway service running on port ${PORT}`);
});
