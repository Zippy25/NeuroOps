import os

# Environment-aware API configuration
class Config:
    # Detect if running in production (Railway sets this)
    IS_PRODUCTION = os.getenv("RAILWAY_ENVIRONMENT") is not None
    
    # Database URL (Railway provides PostgreSQL via DATABASE_URL)
    DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./devops_platform.db")
    
    # API Base URL
    if IS_PRODUCTION:
        # Railway provides this automatically
        API_BASE_URL = os.getenv("RAILWAY_PUBLIC_DOMAIN", "https://your-app.railway.app")
    else:
        API_BASE_URL = "http://127.0.0.1:8000"
    
    # CORS Origins
    CORS_ORIGINS = ["*"]
    
    if IS_PRODUCTION:
        # Add production frontend URL
        FRONTEND_URL = os.getenv("FRONTEND_URL", "https://your-app.onrender.com")
        CORS_ORIGINS.append(FRONTEND_URL)

config = Config()
