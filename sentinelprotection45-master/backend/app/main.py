import os
from datetime import datetime, timedelta
from urllib.parse import urlparse
from fastapi.responses import HTMLResponse
from playwright.async_api import async_playwright
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from pymongo import MongoClient


# Importing your custom forensic services
from .services import gsb_analyzer, whois_analyzer, visual_analyzer

app = FastAPI(
    title="PhySentry - Quantum Intel Core",
    description="Enterprise Threat Intelligence with Zero-Day Math & MongoDB Identity Sync.",
    version="4.0.0"
)

# --- CORS CONFIGURATION (Allows your phone to talk to this API) ---
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# --- MONGODB CONNECTION ---
# If running on local PC: mongodb://localhost:27017
# If running inside Docker: mongodb://host.docker.internal:27017
MONGO_URI = os.environ.get("MONGO_URI", "mongodb://localhost:27017")
try:
    client = MongoClient(MONGO_URI, serverSelectionTimeoutMS=2000)
    db = client.sentinel_prime
    users_collection = db.users

    threats_feed = db.threats_feed 
    otp_collection = db.otp_store   
    reports_collection = db.reports  
    comments_collection = db.comments 

    print("Successfully connected to MongoDB Compass.")
except Exception as e:
    print(f"CRITICAL: Could not connect to MongoDB: {e}")


# =====================================================================
# ENDPOINT: USER SYNC (Auto-Registration & Identity)
# =====================================================================
@app.post("/sync-user")
async def sync_user(request: UserSyncRequest):
    print(f"[Identity] Syncing user: {request.email}")
    try:
        # Check if user exists in MongoDB
        user = users_collection.find_one({"email": request.email})
        
        if not user:
            # AUTO-REGISTRATION: User doesn't exist, create them
            new_user = {
                "email": request.email,
                "google_id": request.google_id,
                "display_name": request.display_name,
                "is_premium": False,  # Default to free tier
                "created_at": datetime.utcnow(),
                "threats_blocked": 0
            }
            users_collection.insert_one(new_user)
            print(f"[Identity] New User Registered: {request.email}")
            return {"status": "registered", "is_premium": False}
        
        # LOGIN: User exists, return their subscription status
        print(f"[Identity] Returning User Logged In: {request.email}")
        return {
            "status": "authenticated", 
            "is_premium": user.get("is_premium", False),
            "display_name": user.get("display_name")
        }
    except Exception as e:
        print(f"MongoDB Error: {e}")
        return {"status": "error", "reason": "Database connection failed"}

# =====================================================================
# ENDPOINT: ANALYZE URL (The Quantum Intel Core)
# =====================================================================


# --- PHASE 5: WEB PORTAL OTP LOGIC ---

@app.post("/web-portal/request-otp")
async def request_otp(data: dict):
    import random
    try:
        otp = str(random.randint(100000, 999999))
        # Logic: Store OTP with 10-minute expiry
        otp_collection.update_one(
            {"email": data['email']},
            {"$set": {"otp": otp, "expires": datetime.utcnow() + timedelta(minutes=10)}},
            upsert=True
        )
        print(f"[Web Portal] OTP Generated for {data['email']}: {otp}") 
        return {"status": "sent", "message": "6-digit verification code generated."}
    except Exception as e:
        raise HTTPException(status_code=500, detail="OTP Generation failed")

# --- STARTUP EVENTS: DATA SEEDING & BROWSER INIT ---

@app.on_event("startup")
async def startup_event():
    print("Quantum Intel Core is booting up...")
    
    # --- BOOTSTRAP: SEED INITIAL THREAT DATA ---
    # If the collection is empty, add these professional OSINT alerts
    try:
        if threats_feed.count_documents({}) == 0:
            print("[OSINT] Seeding initial global threat data...")
            sample_threats = [
                {
                    "name": "Global DHL Phishing Wave",
                    "description": "High-volume phishing campaign impersonating DHL delivery alerts detected in Europe and Africa.",
                    "indicator_count": 45,
                    "created_at": datetime.utcnow()
                },
                {
                    "name": "FNB Typosquatting Alert",
                    "description": "Proactive detection of 12 new domains mimicking fnb.co.za banking portals.",
                    "indicator_count": 12,
                    "created_at": datetime.utcnow()
                },
                {
                    "name": "Microsoft 365 Credential Harvest",
                    "description": "Active OSINT pulse: Malicious PDF attachments targeting enterprise outlook accounts.",
                    "indicator_count": 89,
                    "created_at": datetime.utcnow()
                }
            ]
            threats_feed.insert_many(sample_threats)
            print("[OSINT] Database successfully seeded.")
    except Exception as e:
        print(f"Startup Warning (MongoDB Seed): {e}")

    # Initialize the headless browser for visual analysis
    try:
        await visual_analyzer.initialize_browser()
    except Exception as e:
        print(f"Startup Warning (Browser): {e}")

@app.on_event("shutdown")
async def shutdown_event():
    print("Quantum Intel Core is shutting down...")
    try:
        await visual_analyzer.shutdown_browser()
    except:
        pass

if __name__ == "__main__":
    import uvicorn
    # This must be at the very left margin (no spaces before 'if')
    uvicorn.run("main:app", host="0.0.0.0", port=8080, reload=True)

    from fastapi.responses import HTMLResponse

# --- PHASE 5: THE WEB PORTAL CHECKOUT ---
from fastapi.responses import HTMLResponse, RedirectResponse

# 1. THE CHECKOUT PAGE
@app.get("/checkout", response_class=HTMLResponse)
async def checkout_page(user: str = "agent"):
    # This page now points to the '/success' route below
    return f"""
    <html>
        <head>
            <title>PhySentry Secure Portal</title>
            <style>
                body {{ background: #0B1120; color: white; font-family: sans-serif; text-align: center; padding: 50px; }}
                .card {{ background: #151E32; padding: 30px; border-radius: 20px; border: 1px solid #4C3EE8; display: inline-block; }}
                .btn {{ background: #4C3EE8; color: white; padding: 15px 30px; border-radius: 30px; text-decoration: none; font-weight: bold; display: inline-block; margin-top: 20px; }}
            </style>
        </head>
        <body>
            <div class="card">
                <h1>🛡️ PhySentry Secure Pay</h1>
                <p>Logged in as: <b>{user}</b></p>
                <p>Subscription: <b>Proactive Premium (Monthly)</b></p>
                <!-- NOTICE: This now goes to /success, not the deep link directly -->
                <a href="/success?email={user}" class="btn">COMPLETE SECURE PAYMENT</a>
                <br><br>
                <p style="font-size: 10px; color: gray;">Powered by Quantum Intel Core</p>
            </div>
        </body>
    </html>
    """

# 2. THE SUCCESS LOGIC (This breaks the loop!)
@app.get("/success")
async def payment_success(email: str):
    try:
        # PROACTIVE DATABASE UPDATE: Actually make them premium in MongoDB
        users_collection.update_one(
            {"email": email},
            {"$set": {"is_premium": True}}
        )
        print(f"[Billing] SUCCESS: {email} is now a Premium User.")
        
        # Now, redirect the user back to the app using the Deep Link
        # This will trigger the app to restart and re-sync
        return RedirectResponse(url="physentry://payment-success")
    except Exception as e:
        return {"status": "error", "message": str(e)}