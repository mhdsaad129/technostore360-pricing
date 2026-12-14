from datetime import datetime, timezone
from typing import Dict
import logging
import httpx

from app.config import settings

logger = logging.getLogger(__name__)

FALLBACK_FX_RATES: Dict[str, float] = {
    "USD": 1.0,
    "INR": 84.50,
    "AED": 3.6725,
    "GBP": 0.7850,
    "EUR": 0.9450,
    "SAR": 3.7500,
    "SGD": 1.3400,
}


class FXService:
    """Fetches and caches live exchange rates with USD as the base currency."""

    def __init__(self) -> None:
        self._rates: Dict[str, float] = dict(FALLBACK_FX_RATES)
        self._last_updated: datetime | None = None

    async def refresh_rates(self) -> Dict[str, float]:
        try:
            headers = {}
            if settings.fx_api_key:
                headers["Authorization"] = f"Bearer {settings.fx_api_key}"

            async with httpx.AsyncClient(timeout=10.0) as client:
                resp = await client.get(settings.fx_api_url, headers=headers)
                resp.raise_for_status()
                payload = resp.json()

            rates = payload.get("rates") or payload.get("conversion_rates") or {}
            if rates:
                self._rates.update({k.upper(): float(v) for k, v in rates.items()})
                self._rates["USD"] = 1.0
                self._last_updated = datetime.now(timezone.utc)
        except Exception as exc:
            logger.warning("FX API fetch failed (%s); using cached/fallback rates.", exc)

        return self._rates

    def get_rate(self, currency_code: str) -> float:
        return self._rates.get(currency_code.upper(), 1.0)

    def to_usd(self, amount_local: float, currency_code: str) -> float:
        rate = self.get_rate(currency_code)
        if rate <= 0:
            raise ValueError(f"Invalid FX rate {rate} for {currency_code}")
        return round(amount_local / rate, 4)

    def from_usd(self, amount_usd: float, currency_code: str) -> float:
        rate = self.get_rate(currency_code)
        return round(amount_usd * rate, 2)


fx_service = FXService()
