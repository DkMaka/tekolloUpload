import requests

def check_google_safe_browsing(url: str, api_key: str) -> dict:
    if not api_key:
        return {"is_malicious": False, "reason": "Google Safe Browsing API key not configured."}

    api_url = f"https://safebrowsing.googleapis.com/v4/threatMatches:find?key={api_key}"
    
    payload = {
        "client": {"clientId": "sentinel-prime", "clientVersion": "1.0.0"},
        "threatInfo": {
            "threatTypes": ["MALWARE", "SOCIAL_ENGINEERING", "UNWANTED_SOFTWARE", "POTENTIALLY_HARMFUL_APPLICATION"],
            "platformTypes": ["ANY_PLATFORM"],
            "threatEntryTypes": ["URL"],
            "threatEntries": [{"url": url}]
        }
    }

    try:
        response = requests.post(api_url, json=payload, timeout=5)
        response.raise_for_status()
        data = response.json()
        
        if data.get('matches'):
            threat_type = data['matches'][0].get('threatType', 'UNKNOWN')
            return {"is_malicious": True, "reason": f"Flagged by Google Safe Browsing as {threat_type}."}
        else:
            return {"is_malicious": False, "reason": "No threats found in Google Safe Browsing database."}
    except requests.exceptions.RequestException as e:
        print(f"Error calling Google Safe Browsing API: {e}")
        return {"is_malicious": False, "reason": f"Could not perform check: {e}"}