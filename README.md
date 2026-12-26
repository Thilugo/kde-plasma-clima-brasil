# Clima Brasil

Widget nativo para **KDE Plasma 6** com clima atual, previsão de 7 dias, alertas e previsão oficial do INMET e radar meteorológico animado para os **5.571 municípios do Brasil**.

## Recursos

- **5.571 municípios (27 UFs)** — sem cidade padrão: você escolhe seu município no primeiro uso.
- **Clima atual, 12 horas e 7 dias** — temperatura, sensação, umidade, vento, chuva (mm) e pressão.
- **INMET** — alertas severos ativos (expansíveis) e previsão por período (manhã, tarde e noite).
- **Radar animado** — camadas em tempo real com zoom **Brasil**, **Estado** e **Região**.
- **Atalhos oficiais** — SIMEPAR para PR; INMET e REDEMET para os demais estados.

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
Dados abertos de **INMET** (alertas e previsão por período), **Open-Meteo** (clima atual, horário e fallback automático) e **RainViewer** / **CartoDB** (radar).
