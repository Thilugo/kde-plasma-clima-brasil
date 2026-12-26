# Clima Brasil

Widget nativo para **KDE Plasma 6** com previsão oficial e alertas do **INMET**, fallback automático via **Open-Meteo** e radar meteorológico gratuito em tempo real para os **5.571 municípios do Brasil**.

## Recursos

- **5.571 municípios (27 UFs)** — sem cidade padrão: você escolhe seu município no primeiro uso.
- **INMET como fonte principal** — condição atual por período (manhã, tarde e noite), mínimas/máximas oficiais, nascer/pôr do sol e alertas severos ativos.
- **Open-Meteo como complemento e fallback** — temperatura atual em tempo real, sensação, previsão de 12h e fallback automático caso o servidor do INMET oscile.
- **Radar gratuito sem chave de API** — imagens animadas do **RainViewer** sobre mapa **Esri Canvas** (com rótulos de cidades sobre o radar) nos níveis **Brasil**, **Estado** e **Região**.
- **Atalhos oficiais** — acesso direto aos portais do **INMET** e da **REDEMET**.

## Instalação

### Mais fácil (sem terminal)
1. Baixe `com.brasil.weather.plasmoid` na [última release](https://github.com/Thilugo/kde-plasma-clima-brasil/releases/latest).
2. Clique com o botão direito na área de trabalho ou painel → **Adicionar ou gerenciar widgets...** → **Baixar novos widgets...** → **Instalar widget a partir de arquivo local...**
3. Selecione o arquivo `.plasmoid` baixado.

### Terminal (1 comando)
```bash
curl -fsSL https://github.com/Thilugo/kde-plasma-clima-brasil/releases/latest/download/com.brasil.weather.plasmoid -o /tmp/com.brasil.weather.plasmoid && (kpackagetool6 -t Plasma/Applet -u /tmp/com.brasil.weather.plasmoid || kpackagetool6 -t Plasma/Applet -i /tmp/com.brasil.weather.plasmoid)
```

### A partir do código-fonte
```bash
./install.sh
```

## Testar em janela separada
```bash
plasmawindowed com.brasil.weather
```

## Fontes
Dados abertos e gratuitos (sem necessidade de chave de API): **INMET**, **Open-Meteo**, **RainViewer** e **Esri**.
