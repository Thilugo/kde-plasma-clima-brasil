# Clima Brasil

Widget nativo para **KDE Plasma 6** com previsão oficial e alertas do **INMET**, temperatura observada via **METAR (REDEMET/DECEA)** de aeroportos próximos, fallback automático via **Open-Meteo** e radar meteorológico gratuito para os **5.571 municípios do Brasil**.

## Recursos

- **5.571 municípios (27 UFs)** — sem cidade padrão: você escolhe seu município no primeiro uso.
- **INMET como fonte principal** — condição atual por período (manhã, tarde e noite), mínimas/máximas oficiais, nascer/pôr do sol e alertas severos ativos.
- **METAR / REDEMET (158 aeroportos no Brasil)** — temperatura, umidade, vento e pressão reais observados no aeroporto mais próximo (até 50 km), sem chave de API.
- **Open-Meteo (complemento e fallback)** — previsão de 12h, precipitação (mm) e fallback automático para cidades sem aeroporto próximo ou caso INMET/METAR oscilem.
- **Radar gratuito sem chave de API** — imagens animadas do **RainViewer** sobre mapa **Esri Canvas** (com rótulos de cidades sobre o radar) nos níveis **Região** (`z=7`) e **Município** (`z=10`).
- **Atalhos oficiais** — acesso direto aos portais do **INMET** e da **REDEMET**.


<img width="432" height="581" alt="image" src="https://github.com/user-attachments/assets/400baef5-f09f-4c52-9eb3-e8310babd3fe" />

<img width="432" height="581" alt="image" src="https://github.com/user-attachments/assets/f553c461-bc83-4d9c-8c6a-25c5ec6e95b3" />
Imagens v1.2.0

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

## Fontes e Créditos

As APIs externas (**Open-Meteo**, **RainViewer** e **Esri**) são gratuitas para **uso pessoal e não comercial**:

- **INMET** (Instituto Nacional de Meteorologia — previsão oficial e alertas severos, dados públicos): https://portal.inmet.gov.br/
- **REDEMET / DECEA** (boletins METAR de aeroportos brasileiros, consultados via espelho público **NOAA TGFTP** — Domínio Público): https://redemet.decea.mil.br/ · https://tgftp.nws.noaa.gov/
- **Open-Meteo** ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) — clima em tempo real, previsão horária e fallback automático, gratuito para uso não comercial): https://open-meteo.com/
- **RainViewer** (camadas de radar meteorológico — gratuito para uso pessoal/comunitário): https://www.rainviewer.com/
- **Esri** (*Sources: Esri, HERE, Garmin, © OpenStreetMap contributors, and the GIS User Community* — mapa base e rótulos, gratuito para uso pessoal/não comercial): https://www.esri.com/
- **IBGE** via **kelvins/municipios-brasileiros** (*Copyright (c) 2016 Kelvin S. do Prado — Licença MIT*): https://www.ibge.gov.br/ · https://github.com/kelvins/municipios-brasileiros
- **OurAirports** (coordenadas de aeroportos brasileiros — Domínio Público): https://ourairports.com/

## Licença

Distribuído sob a licença **GPL-3.0-or-later**. Consulte o arquivo [LICENSE](LICENSE) para o texto completo.
