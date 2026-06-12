#!/bin/bash
#
# <xbar.title>Bitcoin Price Ticker (Bipa)</xbar.title>
# <xbar.author>gui</xbar.author>
# <xbar.desc>Mostra o preco do Bitcoin na menu bar (USD/BRL) com variacao 24h.</xbar.desc>
# <xbar.dependencies>bash,curl</xbar.dependencies>
#
# Plugin SwiftBar/xbar. O intervalo de atualizacao esta no nome do arquivo (60s).
# Equivalente macOS do applet Cinnamon em ../linux/bitcoin-price-ticker@gui.
# Usa apenas curl + sed/grep/awk (sem python/jq) para rodar em qualquer macOS.

set -euo pipefail

STATE_DIR="$HOME/.config/btc-bipa"
STATE_FILE="$STATE_DIR/currency"
mkdir -p "$STATE_DIR"

# --- Acao de toggle (auto-invocada pelos itens do menu) ---
if [ "${1:-}" = "toggle" ]; then
    cur=$(cat "$STATE_FILE" 2>/dev/null || echo usd)
    if [ "$cur" = "usd" ]; then echo brl > "$STATE_FILE"; else echo usd > "$STATE_FILE"; fi
    exit 0
fi
if [ "${1:-}" = "set" ] && [ -n "${2:-}" ]; then
    echo "$2" > "$STATE_FILE"
    exit 0
fi

# --- Moeda ativa ---
CURRENCY=$(cat "$STATE_FILE" 2>/dev/null || echo usd)
[ "$CURRENCY" = "brl" ] || CURRENCY=usd

# --- Icone Bipa (base64) ---
ICON_FILE="$(dirname "$0")/icon.b64"
ICON=""
[ -f "$ICON_FILE" ] && ICON=$(cat "$ICON_FILE")

# --- Busca de dados (1 chamada: USD + BRL + variacao 24h) ---
API="https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd,brl&include_24hr_change=true"
RESP=$(curl -s --max-time 15 -H 'User-Agent: btc-bipa-swiftbar' "$API" 2>/dev/null || echo "")

# Extrai um campo numerico do JSON plano (lida com negativos e decimais).
field() { echo "$RESP" | grep -oE "\"$1\":-?[0-9.]+" | head -1 | cut -d: -f2 || true; }

USD=$(field usd)
BRL=$(field brl)
USD_CHG=$(field usd_24h_change)
BRL_CHG=$(field brl_24h_change)

# Sem rede / rate-limit / resposta vazia -> estado de erro discreto.
if [ -z "$USD" ] || [ -z "$BRL" ]; then
    if [ -n "$ICON" ]; then echo "— | image=$ICON"; else echo "₿ —"; fi
    echo "---"
    echo "Bitcoin Price Ticker (Bipa)"
    echo "Sem dados (rede ou limite da CoinGecko) | color=#EF4444"
    echo "Atualizar agora | refresh=true"
    exit 0
fi

# --- Formatacao ---
# Agrupa milhares com virgula e arredonda para inteiro (ticker compacto).
group() { printf "%.0f" "$1" | awk '{n=$0;l=length(n);o="";for(i=1;i<=l;i++){o=o substr(n,i,1);r=l-i;if(r>0&&r%3==0)o=o","}print o}'; }
fmt_pct() { awk -v v="$1" 'BEGIN{printf "%+.2f%%", v}'; }
arrow()   { awk -v v="$1" 'BEGIN{print (v>=0)?"▲":"▼"}'; }
chg_color(){ awk -v v="$1" 'BEGIN{print (v>=0)?"#22C55E":"#EF4444"}'; }

USD_FMT="\$$(group "$USD")"
BRL_FMT="R\$$(group "$BRL")"

if [ "$CURRENCY" = "usd" ]; then
    SYM="$USD_FMT"; CHG="$USD_CHG"; LABEL="USD"
else
    SYM="$BRL_FMT"; CHG="$BRL_CHG"; LABEL="BRL"
fi
ARROW=$(arrow "$CHG")
COLOR=$(chg_color "$CHG")
PCT=$(fmt_pct "$CHG")

# --- Linha da menu bar ---
TITLE="$SYM $ARROW $PCT"
if [ -n "$ICON" ]; then
    echo "$TITLE | image=$ICON color=$COLOR"
else
    echo "₿ $TITLE | color=$COLOR"
fi

# --- Menu suspenso ---
echo "---"
echo "Bitcoin (BTC) | href=https://www.coingecko.com/en/coins/bitcoin"
echo "USD: $USD_FMT  ($(fmt_pct "$USD_CHG")) | color=$(chg_color "$USD_CHG")"
echo "BRL: $BRL_FMT  ($(fmt_pct "$BRL_CHG")) | color=$(chg_color "$BRL_CHG")"
echo "---"
echo "Moeda atual: $LABEL"
echo "Alternar USD ⇄ BRL | bash=\"$0\" param1=toggle terminal=false refresh=true"
echo "Atualizar agora | refresh=true"
echo "---"
echo "Abrir bipa.app | href=https://bipa.app"
