# ♻️ WasteWise AI

### Restaurant Food Waste & Inventory Intelligence System

WasteWise AI is a **SQL-powered analytics and decision-support system** designed to help restaurants identify food waste, understand inventory risk, detect upcoming expiry, compare inventory with demand, and generate actionable recommendations.

> **From "What do we have?" to "What should we do next?"**

---

## 🎯 Problem Statement

Restaurants can lose significant money because of:

- Overproduction
- Expired ingredients
- Spoilage
- Preparation waste
- Overstocking
- Poor demand estimation

Traditional inventory systems mainly answer:

> **"What inventory do we have?"**

WasteWise goes further by asking:

> **"Is this inventory needed, is it at risk, and what should we do about it?"**

---

## 💡 Solution

WasteWise connects restaurant operations data to generate practical business insights.

```text
Orders
   ↓
Menu Items
   ↓
Recipes
   ↓
Ingredient Demand
   ↓
Inventory
   ↓
Expiry Risk
   ↓
Waste Analysis
   ↓
Decision Engine
   ↓
Recommended Action

---

## 📊 Power BI Dashboard

WasteWise AI includes an interactive Power BI dashboard for monitoring restaurant waste, inventory expiry risk, and operational risk.

![WasteWise AI Dashboard](docs/dashboard.png)

---

## 📈 Key Business Insights

### 💰 Waste Cost by Restaurant

| Restaurant | Waste Cost |
|---|---:|
| Urban Tadka | ₹3,632.50 |
| Bengaluru Spice Hub | ₹2,737.50 |
| Green Bowl Cafe | ₹2,381.50 |

Urban Tadka has the highest recorded waste cost, indicating the greatest financial impact among the three restaurants.

### 🗑️ Waste Breakdown

| Waste Type | Waste Cost |
|---|---:|
| Overproduction | ₹3,920.00 |
| Expired | ₹3,564.00 |
| Spoilage | ₹1,012.50 |
| Preparation Waste | ₹255.00 |

Overproduction is the largest waste contributor, followed by expired inventory.

### 🚨 Inventory Risk

The Power BI dashboard identifies inventory approaching expiry and calculates the associated financial exposure, helping restaurants prioritize ingredients that need immediate attention.

### 🧠 WasteWise Risk Score

WasteWise combines:

- Waste rate
- Expiry risk
- Inventory exposure

to generate an overall restaurant risk score and support data-driven operational decisions.

---

## 🛠️ Tech Stack

- MySQL
- SQL
- Power BI
- GitHub
- Data Analytics
