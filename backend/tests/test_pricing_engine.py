from app.config import load_regions_config
from app.services.fx_service import FXService
from app.services.normalizer import normalize_price
from app.services.pricing_engine import CompetitorQuote, calculate_best_price


def test_normalize_annual_tax_inclusive_uae():
    regions = load_regions_config()
    ae = regions["AE"]
    fx = FXService()

    norm = normalize_price(
        raw_price=630.0,
        raw_currency="AED",
        billing_cycle="annual",
        includes_tax=True,
        region=ae,
        fx=fx,
    )
    assert norm.normalized_local_price == 50.0


def test_best_price_respects_margin_floor():
    regions = load_regions_config()
    us = regions["US"]
    fx = FXService()

    rec = calculate_best_price(
        product_sku="MS-M365-BUS-STD",
        technostore_local=13.50,
        wholesale_cost_local=10.00,
        competitors=[
            CompetitorQuote("Competitor A", "competitor", "https://example.com", 11.00, 11.00)
        ],
        region=us,
        fx=fx,
    )
    assert rec.status == "Overpriced"
    assert rec.suggested_best_price_local == 11.76
    assert "margin floor" in rec.rationale
