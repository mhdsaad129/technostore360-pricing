# TechnoStore360 — Global Multi-Region Competitive Price Intelligence

A multi-region competitive price intelligence and dynamic pricing engine built with **FastAPI**, **Playwright/httpx**, **PostgreSQL/SQLite**, and **Next.js (Tailwind CSS)**.

## 1. Running Locally

### Backend (FastAPI + Scraper + Pricing Engine)
```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --reload --port 8000
```

### Frontend (Next.js Dashboard)
```bash
cd frontend
npm install
npm run dev
```
Open `http://localhost:3000` to view the dashboard.

## 2. Adding a New Region Dynamically
Append a new region block to `config/regions.yaml` and click **Refresh All** in the dashboard.

## 3. Deployment
- **Backend:** Deploy `backend/` using `render.yaml` on Render (or Vercel FastAPI).
- **Frontend:** Deploy `frontend/` on Vercel with `NEXT_PUBLIC_API_URL` set to your backend URL.
- **Database:** Execute `db/schema.sql` in PostgreSQL / Supabase and set `DATABASE_URL`.
