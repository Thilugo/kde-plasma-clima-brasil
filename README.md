# Clima Brasil

Widget nativo para **KDE Plasma 6** com previsão oficial e alertas do **INMET**, temperatura observada via **METAR (REDEMET/DECEA)** de aeroportos próximos, fallback automático via **Open-Meteo** e radar meteorológico gratuito para os **5.571 municípios do Brasil**.

## Recursos

- **5.571 municípios (27 UFs)** — sem cidade padrão: você escolhe seu município no primeiro uso.
- **INMET como fonte principal** — condição atual por período (manhã, tarde e noite), mínimas/máximas oficiais, nascer/pôr do sol e alertas severos ativos.
- **METAR / REDEMET (158 aeroportos no Brasil)** — temperatura, umidade, vento e pressão reais observados no aeroporto mais próximo (até 50 km), sem chave de API.
- **Open-Meteo (complemento e fallback)** — previsão de 12h, precipitação (mm) e fallback automático para cidades sem aeroporto próximo ou caso INMET/METAR oscilem.
- **Radar gratuito sem chave de API** — imagens animadas do **RainViewer** sobre mapa **Esri Canvas** (com rótulos de cidades sobre o radar) nos níveis **Brasil**, **Estado** e **Região**.
- **Atalhos oficiais** — acesso direto aos portais do **INMET** e da **REDEMET**.


<img width="432" height="581" alt="image" src="https://github.com/user-attachments/assets/400baef5-f09f-4c52-9eb3-e8310babd3fe" />

<img width="432" height="581" alt="image" src="https://github.com/user-attachments/assets/f553c461-bc83-4d9c-8c6a-25c5ec6e95b3" />




## Instalação

### Mais fácil (sem terminal)
1. Baixe `com.brasil.weather.plasmoid` na [última release](https://github.com/Thilugo/kde-plasma-clima-brasil/releases/latest).
2. Clique com o botão direito na área de trabalho ou painel → **Adicionar ou gerenciar widgets...** → **Baixar novos widgets...** → **Instalar widget a partir de arquivo local...**
3. Selecione o arquivo `.plasmoid` baixado.

### Terminal (1 comando)
```bash
curl -fsSL https://github.com/Thilugo/kde-plasma-clima-brasil/releases/latest/download/com.brasil.weather.plasmoid -o /tmp/com.brasil.weather.plasmoid && (kpackagetool6 -t Plasma/Applet -u /tmp/com.brasil.weather.plasmoid || kpackagetool6 -t Plasma/Applet -i /tmp/com.brasil.weather.plasmoid) && systemctl --user restart plasma-plasmashell.service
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
Dados abertos e gratuitos (sem chave de API): **INMET**, **METAR / REDEMET (espelho público WMO/NOAA)**, **Open-Meteo**, **RainViewer** e **Esri**.
