import whois
from urllib.parse import urlparse
from datetime import datetime, timezone

def get_domain_age(url: str) -> dict:
    try:
        domain = urlparse(url).netloc
        if not domain:
            return {"is_suspicious": False, "reason": "Could not parse domain from URL."}

        w = whois.whois(domain)

        if not w.creation_date:
            return {"is_suspicious": True, "reason": "Domain creation date could not be found (WHOIS privacy?)."}

        creation_date = w.creation_date[0] if isinstance(w.creation_date, list) else w.creation_date
        
        if hasattr(creation_date, 'tzinfo') and creation_date.tzinfo is None:
            creation_date = creation_date.replace(tzinfo=timezone.utc)
            
        now = datetime.now(timezone.utc)
        age = (now - creation_date).days

        if age < 30:
            return {"is_suspicious": True, "reason": f"Domain is extremely new (only {age} days old).", "age_days": age}
        
        return {"is_suspicious": False, "reason": "Domain age is acceptable.", "age_days": age}
    except Exception as e:
        print(f"WHOIS lookup failed for domain {urlparse(url).netloc}: {e}")
        return {"is_suspicious": True, "reason": "WHOIS lookup failed. This is a common tactic for malicious domains.", "error": str(e)}