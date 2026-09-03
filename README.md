# 🌾 KisanAI

An AI-powered agriculture assistant for farmers — combining plant disease detection, fertilizer recommendations, satellite crop monitoring, live market prices, and government scheme guidance into one mobile app.

<p>
  <img src="https://img.shields.io/badge/FastAPI-009688?style=for-the-badge&logo=fastapi&logoColor=white" alt="FastAPI" />
  <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white" alt="Python" />
  <img src="https://img.shields.io/badge/Private-000000?style=for-the-badge" alt="Private" />
</p>

## 📖 Overview

Farmers today have to piece together crop health checks, fertilizer advice, market prices, and government scheme eligibility from scattered sources. KisanAI puts all of it in one Flutter app backed by a FastAPI + GPT service, so a farmer can photograph a diseased leaf, check a field's satellite health trend, see today's local market price, and find a relevant scheme — without leaving the app.

## ✨ Features

### 🌱 Plant Disease Detection
Upload or capture a photo of a crop leaf and get a disease diagnosis, powered by a model trained via `train.py`.
> _Dataset, crop/disease coverage, and accuracy — add specifics here once you have them written down; worth including for credibility._

### 🧪 Fertilizer Recommendations
Get fertilizer guidance based on the diagnosed crop and condition.
> _Note whether this is rule-based, model-driven, or GPT-generated — changes how you'd describe it._

### 🛰️ Satellite Crop Monitoring
Track field/crop health over time using satellite imagery.
> _Name the actual data source (e.g. Sentinel Hub, NDVI-based) once decided — right now this just says "satellite imagery," which is vague._

### 💰 Live Market Prices
Real-time crop prices relayed from **Agmarknet** via a scheduled GitHub Actions workflow (`Market Price Relay`).

### 🏛️ Government Scheme Guidance
Helps farmers discover and understand relevant government schemes.
> _Worth specifying: curated database matched by rules, or the GPT model reasoning over scheme criteria? Meaningfully different claims._

### 🤖 AI Chat Assistant
GPT-backed conversational guidance through the FastAPI backend.
> _Which model, and what's it scoped to answer — general farming Q&A, or tied to the user's specific crop/location/history?_

## 🛠️ Tech Stack

| Layer | Tech |
|---|---|
| Backend | FastAPI (Python) |
| AI / Model | GPT-based model + custom-trained disease detection model |
| Mobile App | Flutter (`kisanai_app/`) |
| Mobile CI/CD | Codemagic (`codemagic.yaml`) |
| Market data | Agmarknet, relayed via scheduled GitHub Actions |

## 📁 Project Structure

```
KisanAI/
├── .github/workflows/     # CI — including the Market Price Relay job
├── backend/                # FastAPI service + GPT integration
├── kisanai_app/              # Flutter mobile app (incl. satellite monitoring)
├── train.py                    # Disease detection model training
├── requirements.txt              # Backend Python dependencies
├── codemagic.yaml                  # Flutter CI/CD config
├── devtools_options.yaml              # Flutter DevTools config
└── CHANGES.md                          # Changelog
```

## 🚀 Getting Started

### Backend

```bash
cd backend
pip install -r requirements.txt
```

Set up your environment variables (API keys for the GPT model, Agmarknet, and any satellite imagery provider) before running the FastAPI service.

### Mobile app

```bash
cd kisanai_app
flutter pub get
flutter run
```

Mobile builds are automated via Codemagic (`codemagic.yaml`).

## ⚠️ Known Issue

The **Market Price Relay** GitHub Actions workflow has been failing on recent runs — worth checking the Actions tab and the relay's Agmarknet fetch logic before relying on live price data.

## 👤 Author

**Akshay C P**
[GitHub](https://github.com/akshaycpdev) · [LinkedIn](https://www.linkedin.com/in/akshaycp05/)
