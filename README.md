# Clima Brasil — Widget para KDE Plasma 6

Widget nativo (Plasmoid) para KDE Plasma 6 com clima atual, previsão horária, previsão de 7 dias e radar meteorológico animado para todos os **5.571 municípios do Brasil** (27 estados/DF, com Curitiba - PR como padrão).

## Recursos

- **Cobertura nacional**: 5.571 municípios brasileiros com código IBGE, UF, latitude/longitude, busca instantânea sem acentos e filtro por estado (UF).
- **Integração oficial INMET (Brasil)**:
  - **Alertas meteorológicos severos ativos** (*Perigo Potencial*, *Perigo* e *Grande Perigo*) com cards expansíveis (riscos, instruções e link para `alertas2.inmet.gov.br`), indicador no ícone do painel e destaque no tooltip.
  - **Previsão oficial por período** (*Manhã*, *Tarde* e *Noite*) com resumo em português, vento, nascer/pôr do sol, estação do ano e resumo oficial nos tooltips da previsão de 7 dias.
  - Cache em memória de alertas (10 min) para troca rápida de cidades e degradação silenciosa caso a API do INMET oscile.
- **Fusos horários automáticos**: consulta Open-Meteo com `timezone=auto`, respeitando corretamente os 4 fusos horários do Brasil.
- **Clima atual**: temperatura, sensação térmica, ícone Breeze adaptado para dia/noite e descrição em português.
- **Detalhes extras**: umidade relativa, velocidade e direção do vento, precipitação (mm) e pressão atmosférica (hPa).
- **Previsão horária (12h)** e **7 dias**: mínima/máxima com barra visual de variação e probabilidade/volume de chuva.
- **Radar meteorológico animado**: imagens em tempo real do **RainViewer** sobre mapa **CartoDB** (tema claro/escuro automático), com controles de play/pause, slider de quadros, 3 níveis de zoom (**Brasil z=4** / **Estado z=6** / **Região z=8**) e marcador exato da cidade selecionada.
- **Atalhos oficiais contextuais**:
  - **Paraná (PR)**: previsão e radar do **SIMEPAR**.
  - **Demais estados**: previsão do **INMET** e radar da **REDEMET (DECEA)**.
- **Suporte a endpoint futuro**: campo opcional nas configurações para conectar uma API JSON personalizada (placeholders `{ibge}`, `{uf}`, `{lat}`, `{lon}` com fallback automático para Open-Meteo).

## Fontes de dados

O widget utiliza arquitetura híbrida com três fontes abertas e gratuitas:

- **INMET** (`apiprevmet3.inmet.gov.br`): alertas meteorológicos severos ativos e previsão oficial por período (manhã/tarde/noite) usando o código IBGE do município.
- **Open-Meteo**: clima atual em tempo real, sensação térmica, previsão horária (12h), volume de chuva em mm, pressão atmosférica e fallback automático caso o INMET fique indisponível.
- **RainViewer**: imagens de radar meteorológico em tempo real sobre mapa CartoDB.

O portal público do SIMEPAR (`www.simepar.br`) não oferece API pública aberta e utiliza proteção anti-bot (Cloudflare challenge); por isso, para municípios do Paraná, o widget mantém atalhos diretos para abrir o site e o radar oficial do SIMEPAR no navegador (e **INMET** / **REDEMET** para os demais estados).

## Instalação e atualização

```bash
chmod +x install.sh
./install.sh
```

O script remove automaticamente o pacote antigo `com.parana.weather` (se estiver instalado) e instala/atualiza `com.brasil.weather`.

Para adicionar ao desktop ou painel:
1. Clique com o botão direito na área de trabalho ou painel → **Adicionar ou gerenciar widgets...**
2. Busque por **Clima Brasil** e arraste para o local desejado.

## Pré-visualização rápida

```bash
plasmawindowed com.brasil.weather
```

## Endpoint personalizado (opcional)

Nas configurações do widget (**Geral → Endpoint API**), você pode informar uma URL com os placeholders `{ibge}`, `{uf}`, `{lat}` e `{lon}`. O endpoint pode retornar:

1. Um JSON no mesmo formato do Open-Meteo (`current`, `hourly`, `daily`), **ou**
2. Um JSON normalizado com `source`, `updatedAt`, `current` (`temperature`, `feelsLike`, `humidity`, `precipitation`, `weatherCode`, `isDay`, `windSpeed`, `windDirection`, `pressure`), `hourly` e `daily`.

Caso o endpoint personalizado falhe ou retorne JSON inválido, o widget alterna automaticamente para o Open-Meteo.
