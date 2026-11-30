git# Anomaly Intelligence Score (AIS) — como funciona

> Documento de referência do detector de anomalias do CryptoMega (modelo
> **v2**). Tudo aqui descreve o que o código faz de fato; nenhum valor é
> inventado ou estimado fora dos candles reais da Binance.

Arquivos principais:

| Arquivo | Papel |
|---|---|
| `lib/services/anomaly_detector_service.dart` | Cálculo do AIS (`AnomalyDetector`, `AisParams`) |
| `lib/services/indicators.dart` | RSI, mediana, MAD, média aparada |
| `lib/services/anomaly_notification_policy.dart` | Quando notificar |
| `lib/services/anomaly_interpreter.dart` | Texto "Leitura do detector" |
| `lib/features/anomaly/anomaly_hunter_controller.dart` | Modo Caçador (varredura periódica) |
| `lib/data/repositories/anomaly_repository.dart` | Persistência no SQLite |

---

## 1. Visão geral

O AIS responde a uma pergunta: **"o último candle de 5 minutos é anormal em
relação ao comportamento recente do mercado?"** A resposta é um número de
**0 a 11** — a intensidade das evidências — mais uma **direção** (alta, baixa
ou neutra).

O AIS é **independente** dos limites manuais UP/DOWN. Os alertas manuais
continuam funcionando como sempre; o detector só roda quando o **Modo
Caçador** está ativado e apenas com o app aberto (não há serviço em segundo
plano).

## 2. Fluxo completo

```
Binance klines 5m (100 candles) ── a cada 30 s ──┐
                                                 ▼
             descarta o último candle (ainda em formação)
                                                 ▼
                 AnomalyDetector.analyze(candles fechados)
                                                 ▼
                    AIS < 2 ? → "Normal": não grava
                                                 ▼
          grava em anomaly_events (único por símbolo + candle)
                                                 ▼
   AnomalyNotificationPolicy → só AIS ≥ 7 (crítica) pode notificar
```

* Menos de **60 candles** ou qualquer candle inválido (preço ≤ 0, NaN) →
  nenhuma análise. O app mostra "Candles insuficientes" em vez de inventar.
* Só o **último candle fechado** é analisado a cada varredura.
* O mesmo candle nunca é gravado duas vezes (consulta + restrição `UNIQUE`).

## 3. Linha de base robusta (novidade da v2)

Cada indicador compara o último candle com o "normal" recente. O "normal" é
calculado sobre **48 candles (4 horas)** que ficam **antes dos 3 candles mais
recentes**:

```
candles:  [ ... 48 candles de linha de base ... ][ c-3 ][ c-2 ][ último ]
                       ▲ referência                 ▲ zona do evento
```

Por que isso importa:

1. **O evento não contamina a referência.** Na v1 os 2–3 candles de um
   movimento forte entravam na própria média, "normalizando" a anomalia.
2. **Estatística resistente a picos antigos.** Um spike isolado de volume ou
   um candle de +3% de duas horas atrás não esconde uma anomalia nova:
   * Retornos → **mediana** e **MAD** (desvio absoluto mediano):
     `sigma = 1,4826 × MAD` (equivale ao desvio-padrão em dados normais).
   * Volume e amplitude → **média aparada** (descarta os 10% maiores valores).

Piso de segurança: `sigma` nunca é menor que **0,05%**, para que mercado
quase parado não gere z-scores absurdos.

## 4. Os seis indicadores (0–11 pontos)

| # | Indicador | Máx | 1 ponto | 2 pontos | Lado |
|---|---|---:|---|---|---|
| 1 | Oscilação anormal de preço | 2 | z absoluto ≥ 2 | z absoluto ≥ 3 | alta/baixa |
| 2 | Volume fora do padrão | 2 | volume ≥ 2× a média | ≥ 3× | alta/baixa |
| 3 | Aceleração do movimento | 2 | retorno ≥ 1,5× o do candle anterior (mesma direção) | e ainda o anterior > o antepenúltimo | alta/baixa |
| 4 | Volatilidade anormal | 2 | amplitude (true range) ≥ 1,5× a média | ≥ 2,5× | **sem lado** |
| 5 | Rompimento de suporte/resistência | 2 | fecha além da máxima/mínima dos 48 candles anteriores | …e a distância ≥ 25% do true range médio | alta/baixa |
| 6 | Divergência de volume | 1 | houve rompimento **sem** volume (< 1× a média) | — | segue o rompimento |

Detalhes:

* `z = (retorno_do_candle − mediana) / sigma`, com retorno = fechamento ÷
  fechamento anterior − 1.
* Movimentos menores que **0,03%** não têm direção (ficam sem lado).
* *True range* = maior entre (máx−mín), |máx−fech. anterior|, |mín−fech. anterior|.
* Suporte/resistência usa os 48 candles anteriores **incluindo** os recentes,
  porque um rompimento é um **novo extremo**.

## 5. Como o AIS é calculado (sem misturar alta e baixa)

1. Cada indicador direcional (1, 2, 3 e 5) pertence a um lado:
   **alta** (+1) ou **baixa** (−1), conforme o sinal do movimento/rompimento.
2. Somam-se os lados separadamente:
   * `score_up`   = pontos dos indicadores 1+2+3+5 que apontam para cima (máx. 8)
   * `score_down` = idem para baixo (máx. 8)
   * `score_volatility` = pontos do indicador 4 (máx. 2)
3. O **lado dominante** é o maior entre `score_up` e `score_down`.
   * Se houver **empate com pontos** (sinais contraditórios), o lado
     direcional vale **0** — sinais opostos nunca são somados.
4. **AIS = lado dominante + volatilidade + divergência**
   (a divergência só conta se o rompimento for do lado dominante).
5. Como a soma usa só o lado dominante, o máximo é 8 + 2 + 1 = **11**.
   A soma dos pontos por indicador gravados no evento é sempre igual ao AIS.

### Direção do evento

* `up` / `down`: lado dominante com **pelo menos 2 pontos** e sem empate.
* `neutral`: caso contrário. **Volatilidade sozinha nunca vira "queda"**.

### Classificação

| AIS | Classe | Notifica? | Grava? |
|---|---|---|---|
| 0–1 | Normal | não | não |
| 2–3 | Atenção | não | sim |
| 4–6 | Anomalia forte | não | sim |
| 7–11 | Anomalia crítica | **sim** (com regras anti-repetição) | sim |

## 6. Exemplo trabalhado

Mercado calmo (≈ ±0,04% por candle, volume 100). Então três candles de queda
de 0,1%, 0,2% e **0,6%**, o último com volume 400:

| Indicador | Medida | Pontos |
|---|---|---:|
| Preço | retorno −0,60%, sigma ≈ 0,059% → z ≈ −10 | 2 (baixa) |
| Volume | 400 ÷ 100 = 4× | 2 (baixa) |
| Aceleração | 0,6% ≥ 1,5×0,2% e 0,2% > 0,1% | 2 (baixa) |
| Rompimento | fecha bem abaixo da mínima de 4 h | 2 (baixa) |
| Volatilidade | amplitude ≈ 7× a média | 2 |
| Divergência | volume alto → não há | 0 |

`score_down = 8`, `score_up = 0`, `score_volatility = 2` → **AIS = 8 + 2 = 10**
(crítica, direção **baixa**). Este cenário é coberto pelos testes unitários.

## 7. Notificações (Modo Caçador)

Somente **anomalias críticas (AIS ≥ 7)** notificam. Para não repetir:

1. **Deduplicação por candle** (banco): o mesmo candle não gera 2 eventos.
2. **Continuação do episódio**: se o candle anterior já foi crítico na mesma
   direção, é o mesmo episódio e não notifica de novo. Uma escalada de
   "forte" para "crítica" **notifica**.
3. **Cooldown de 60 minutos por direção**, lido do SQLite (`notified_at`),
   então continua valendo depois de fechar e reabrir o app.

O interruptor é persistido (`anomaly_hunter_enabled_v1`). Com o Modo Caçador
desligado nenhuma notificação do detector é gerada; os alertas manuais seguem
normais.

## 8. O que é gravado em cada evento (`anomaly_events`)

Colunas estruturadas: símbolo, abertura do candle, hora da detecção, preço,
`score_up`, `score_down`, `score_volatility`, `ais_score`, classificação,
direção, volume relativo, RSI, notificado/horário, status de avaliação.

JSON complementar (`indicators_json`, `details_json`):

* `indicators_json`: pontos contabilizados por indicador
  (`abnormal_price`, `high_volume`, `acceleration`, `volatility`,
  `support_break`, `volume_divergence`).
* `details_json`: `model_version` (**2**), retorno %, z-score, razão do true
  range, máxima/mínima da janela, lado do rompimento, flag de contradição,
  variação em 3 candles e `rsi_zone`.

O `model_version` permite distinguir eventos de calibrações diferentes no
futuro sem reprocessar o histórico.

## 9. Leitura do detector

A tela de detalhes mostra uma frase gerada **a partir dos números reais** do
evento (ex.: *"Sinais de pressão vendedora anormal: queda de 0,60% no candle
de 5 min, volume 4,0x a média, rompimento da mínima das últimas 4 horas…"*).
Não usa IA, não afirma causas e só cita indicadores que pontuaram. O RSI
aparece apenas como **contexto** (sobrevendido < 30, sobrecomprado > 70) e
**não altera** a pontuação.

## 10. Resumo diário

Calculado por SQL sobre `anomaly_events`:

* **Pontuação do dia = MAIOR AIS** do dia (nunca a soma).
* Quantidade de eventos, críticas, fortes, atenção, de alta, de baixa e neutras
  são mostradas **separadamente**.
* Dias sem eventos mostram "—", nunca zero inventado como nota.

## 11. AI Performance Score (previsões do Gemini)

Ainda **indisponível** até existirem previsões reais avaliadas.

* Considera apenas previsões **corretas + incorretas**; pendentes e
  inconclusivas ficam de fora.
* Mínimo de **30 previsões decididas**; abaixo disso:
  *"Dados insuficientes para calcular o desempenho."*
* Nota = **limite inferior do intervalo de Wilson (95%)** da taxa de acerto
  × 100. Assim 10/10 vale menos que 300/300, e a nota nunca superestima.

## 12. Parâmetros (`AisParams`)

| Parâmetro | Valor |
|---|---|
| Intervalo / janela | 5 min / 48 candles |
| Mínimo de candles | 60 |
| Candles excluídos da linha de base | 3 |
| Fração aparada (volume/amplitude) | 10% |
| z de preço (1 / 2 pts) | 2,0 / 3,0 |
| Volume (1 / 2 pts) | 2× / 3× |
| Amplitude (1 / 2 pts) | 1,5× / 2,5× |
| Crescimento para aceleração | 1,5× |
| Rompimento forte | ≥ 25% do true range médio |
| Divergência | volume < 1× |
| Movimento mínimo com direção | 0,03% |
| Piso do sigma | 0,05% |
| Gravar eventos com AIS ≥ | 2 |
| Notificar com AIS ≥ | 7 |
| Cooldown por direção | 60 min |
| Varredura | a cada 30 s |

## 13. Limitações conhecidas

* Os limiares são um **ponto de partida** técnico. Só dados reais acumulados
  dirão se geram alertas demais ou de menos; ajuste em `AisParams`.
* O detector só enxerga o **último candle fechado**; com o app fechado nada é
  analisado (sem monitoramento em segundo plano).
* O AIS mede **intensidade da anomalia**, não prevê o próximo movimento.
  Previsões e sua avaliação (acerto/erro) virão em uma etapa própria.
* Candles de 5 min são ruidosos em horários de baixa liquidez; a linha de
  base robusta reduz, mas não elimina, falsos positivos.

## 14. Histórico de versões do modelo

| Versão | Mudanças |
|---|---|
| v1 | Média e desvio-padrão sobre os 48 candles anteriores (incluindo o próprio evento recente) |
| **v2** | Linha de base sem os 3 candles recentes; mediana/MAD para retornos; média aparada para volume e amplitude; contexto de RSI; variação em 3 candles; gravação de `model_version`; texto "Leitura do detector" |
