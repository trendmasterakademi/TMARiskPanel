# TMA Risk Panel — Position Size Dashboard for MetaTrader 5

![MQL5](https://img.shields.io/badge/MQL5-Indicator-007acc?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-MetaTrader%205-orange?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-green?style=flat-square)
![Compile](https://img.shields.io/badge/Build-0%20errors%20%2F%200%20warnings-brightgreen?style=flat-square)

A lightweight on-chart dashboard that answers the one question every trader asks before clicking Buy/Sell:

> **"How many lots can I open if I risk X% with this stop?"**

No trading code, no DLLs, no external dependencies — a single ~250-line indicator file you can read in five minutes.

<!-- screenshot: add Screenshot.png and uncomment
![TMA Risk Panel on GOLD H1](Screenshot.png)
-->

## Features

- **Live position sizing** — lot size computed from your risk (% of equity *or* fixed money) and stop-loss distance, refreshed every second
- **Two stop models** — SL distance as a raw point value or as an **ATR multiple** (volatility-adaptive)
- **Correct contract math** — uses `SYMBOL_TRADE_TICK_SIZE` / `SYMBOL_TRADE_TICK_VALUE` scaling, so it is accurate on Forex pairs, metals, index CFDs and crypto CFDs alike — not just 5-digit FX
- **Broker-safe normalization** — result is rounded **down** to the symbol's volume step and clamped to min/max volume, so the displayed lot never exceeds your intended risk
- **Real risk readout** — after rounding, the panel shows the *actual* money at risk, not the theoretical one
- **Clean lifecycle** — all chart objects are prefixed and fully removed on deinit; works on any timeframe and symbol

## Installation

1. Copy `TMA_RiskPanel.mq5` into your terminal's `MQL5\Indicators\` folder
   (MetaTrader 5 → File → Open Data Folder).
2. Compile in MetaEditor (F7) — builds with **0 errors / 0 warnings**.
3. Drag **TMA_RiskPanel** onto any chart.

## Inputs

| Input | Default | Description |
|---|---|---|
| `InpRiskPercent` | `1.0` | Risk per trade as % of account equity |
| `InpRiskMoney` | `0.0` | Fixed risk amount in account currency; when > 0 it overrides the % model |
| `InpUseATRStop` | `true` | Define SL distance as an ATR multiple |
| `InpATRMultiplier` | `1.5` | SL = ATR × this value (ATR mode) |
| `InpSLPoints` | `300` | SL distance in points (when ATR mode is off) |
| `InpATRPeriod` | `14` | ATR period |
| `InpCorner`, `InpX`, `InpY` | — | Panel anchor corner and pixel offsets |
| `InpFontSize`, `InpColor*` | — | Panel styling |

## The math

```
risk_money   = equity × risk% / 100        (or the fixed amount)
sl_distance  = ATR × multiplier            (or points × point size)
loss_per_lot = sl_distance / tick_size × tick_value
lots         = ⌊ risk_money / loss_per_lot / volume_step ⌋ × volume_step
```

Rounding is always **toward zero**: the tool prefers risking slightly less than your target over risking more.

## Why an indicator and not an EA?

Because position sizing is a *pre-trade decision aid*. Shipping it as an indicator means it can never place, modify or close an order — safe to run on funded/prop accounts with strict EA rules.

## License

[MIT](LICENSE) — free for personal and commercial use. Attribution appreciated.

---

**Trend Master Akademi** — algorithmic trading systems for MetaTrader, TradingView and NinjaTrader.
📫 [info@trendmasterakademi.com](mailto:info@trendmasterakademi.com) · [Upwork](https://www.upwork.com/freelancers/trendmasterakademi) · [TradingView](https://www.tradingview.com/u/trendmastera/) · [MQL5](https://www.mql5.com/en/users/trendmasterakademi)
