# Bitcoin Price Ticker (Bipa)

Mostra o preço atual do Bitcoin (USD/BRL) com a variação das últimas 24h, com o ícone da Bipa.
Funciona em **macOS** (menu bar) e **Linux/Cinnamon** (painel) — o instalador detecta o sistema sozinho.

![ícone Bipa](linux/bitcoin-price-ticker@gui/icon.png)

## Instalação

```bash
git clone https://github.com/gos-91/InstallBTC TickerBTC
cd TickerBTC
chmod +x install.sh
./install.sh
```

O `install.sh` detecta o sistema operacional (`uname`) e instala o caminho correto:

| Sistema | O que é instalado | Onde aparece |
|---------|-------------------|--------------|
| **macOS** | Plugin do [SwiftBar](https://github.com/swiftbar/SwiftBar) | Menu bar (canto superior direito) |
| **Linux** (Cinnamon) | Applet do Cinnamon | Painel |

### macOS — detalhes

- O instalador instala o **SwiftBar** via Homebrew se ele ainda não existir
  (`brew install --cask swiftbar`). Se você não tiver o Homebrew, instale o SwiftBar
  manualmente pelas [releases](https://github.com/swiftbar/SwiftBar/releases) e rode o script de novo.
- **Não precisa de conta Apple Developer nem notarização**: o que você roda é um *script*
  do SwiftBar (o próprio SwiftBar já é assinado pela Apple), então não há aviso do Gatekeeper.
- Clique no ícone na menu bar para **alternar USD ⇄ BRL**, atualizar na hora ou abrir o bipa.app.

### Linux — detalhes

- Funciona **apenas no Cinnamon**. Em GNOME/KDE o applet não terá efeito.
- Após instalar: botão direito no painel → *Applets* → aba *Gerenciar* →
  procure "Bitcoin Price Ticker" → **+** para adicionar.

## Estrutura

```
TickerBTC/
├── install.sh                       # instalador universal (detecta o SO)
├── macos/
│   ├── bitcoin-bipa.60s.sh          # plugin SwiftBar (atualiza a cada 60s)
│   └── icon.b64                      # ícone Bipa em base64
└── linux/
    └── bitcoin-price-ticker@gui/    # applet Cinnamon
```

## Como funciona

Ambas as versões consultam a API pública da [CoinGecko](https://www.coingecko.com/)
(`/simple/price`) — sem chave de API. A variação exibida é a das últimas 24h.

## Atualizar

```bash
cd TickerBTC && git pull && ./install.sh
```
