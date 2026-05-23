from playwright.async_api import async_playwright, Page
from urllib.parse import urlparse
from bs4 import BeautifulSoup
import asyncio

browser = None
playwright_instance = None

async def initialize_browser():
    global playwright_instance, browser
    playwright_instance = await async_playwright().start()
    browser = await playwright_instance.chromium.launch(headless=True)
    print("Headless browser initialized for visual analysis.")

async def shutdown_browser():
    if browser:
        await browser.close()
    if playwright_instance:
        await playwright_instance.stop()
    print("Headless browser shut down.")

async def analyze_page_structure(url: str) -> dict:
    if not browser:
        raise Exception("Browser is not initialized.")

    page = None
    try:
        context = await browser.new_context(
            user_agent='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
            ignore_https_errors=True
        )
        page = await context.new_page()
        await page.goto(url, timeout=15000, wait_until='domcontentloaded')
        await asyncio.sleep(2)

        content = await page.content()
        await context.close()

        soup = BeautifulSoup(content, 'lxml')
        
        score = 0
        reasons = []

        password_fields = soup.find_all('input', attrs={'type': 'password'})
        if password_fields:
            score += 4
            reasons.append("Contains password input field(s).")

        text_content = soup.get_text().lower()
        login_keywords = ['sign in', 'log in', 'password', 'username', 'email address', 'account']
        found_keywords = sum(1 for keyword in login_keywords if keyword in text_content)
        if found_keywords >= 2:
            score += 3
            reasons.append(f"Contains {found_keywords} login-related keywords.")
        
        page_title = soup.title.string.lower() if soup.title else ""
        brands = ['google', 'microsoft', 'facebook', 'apple', 'amazon', 'paypal']
        for brand in brands:
            if brand in page_title and brand not in urlparse(url).netloc:
                score += 5
                reasons.append(f"Page title mentions '{brand}' but the domain does not match.")
                break
        
        if score >= 6:
            return {"is_suspicious_clone": True, "reason": f"High probability of being a phishing clone. Heuristic Score: {score}. Details: " + " ".join(reasons), "score": score}

        return {"is_suspicious_clone": False, "reason": "Page structure does not strongly indicate a phishing clone.", "score": score}
    except Exception as e:
        if page and page.context:
            await page.context.close()
        raise e