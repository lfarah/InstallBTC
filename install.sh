#!/bin/bash

# Script para instalar o applet Bitcoin Price Ticker para Cinnamon

# Define o nome do diretório do applet
APPLET_DIR="bitcoin-price-ticker@gui"

# Define o diretório de destino dos applets do Cinnamon
DEST_DIR="$HOME/.local/share/cinnamon/applets"

# Verifica se o diretório do applet a ser instalado existe
if [ ! -d "$APPLET_DIR" ]; then
    echo "Erro: Diretório do applet '$APPLET_DIR' não encontrado."
    echo "Por favor, execute este script a partir da mesma pasta onde o diretório '$APPLET_DIR' está localizado."
    exit 1
fi

# Cria o diretório de destino se ele não existir
mkdir -p "$DEST_DIR"

# Copia a pasta do applet para o diretório de destino
echo "Instalando o applet em: $DEST_DIR"
cp -r "$APPLET_DIR" "$DEST_DIR/"

# Verifica se a cópia foi bem-sucedida
if [ $? -eq 0 ]; then
    echo ""
    echo "Instalação concluída com sucesso!"
    echo "Para ativar, siga os passos:"
    echo "1. Clique com o botão direito no seu painel do Cinnamon e selecione 'Applets'."
    echo "2. Vá para a aba 'Download'."
    echo "3. Procure por 'Bitcoin Price Ticker' e adicione-o ao painel."
    echo "   (Pode ser necessário reiniciar o Cinnamon: Alt+F2, digite 'r' e pressione Enter)."
else
    echo "Erro: A instalação falhou. Não foi possível copiar os arquivos."
    exit 1
fi

exit 0
