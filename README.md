# Torneio de 8 Equipas: Estatísticas Individuais de Jogadores

Projeto semestral de **Programação Funcional** em Haskell.
**Fase atual: Fase 2 (lógica funcional e transformação de dados).**

Grupo: PLO3GR02 · Elementos: André Machado Al2025168037, Tomás Monteiro Al2025156384, Guilherme Silva Al2025156920

## Descrição

Sistema que regista as estatísticas de cada jogador (golos, assistências,
remates, passes, desarmes, faltas, cartões) e de cada equipa (cantos e
foras de jogo) em todos os jogos de um torneio eliminatório de 8 equipas:

    Quartos de final (4 jogos) -> Meias-finais (2 jogos) -> Final (1 jogo)

A partir desses registos, o programa calcula resultados, quem passa de
fase, o campeão, o melhor marcador, o melhor assistente, percentagens de
passe e totais de cantos e foras de jogo por equipa.

## Requisitos

- [GHCup](https://www.haskell.org/ghcup/), que instala o **GHC** e o **cabal**.

## Compilar e executar

Na pasta do projeto:

```bash
cabal build
cabal run
```

Para correr os testes:

```bash
cabal test
```

Para experimentar funções no interpretador:

```bash
cabal repl
```

```haskell
ghci> import DadosTeste
ghci> import Torneio
ghci> golosCasa jogo1
2
ghci> eNome <$> campeao torneio
Just "Baião"
```

## Estrutura

    torneio-stats/
    ├── README.md
    ├── cabal.project
    ├── torneio-stats.cabal
    ├── src/
    │   ├── Model.hs        -- tipos de dados do domínio
    │   ├── Stats.hs        -- estatísticas individuais (totais, %, melhores)
    │   ├── Torneio.hs      -- resultados, vencedores, fases, cantos/foras de jogo
    │   ├── Ranking.hs      -- rankings e índice de desempenho
    │   ├── Validacao.hs    -- validação dos dados com Either
    │   └── DadosTeste.hs   -- 8 equipas e 7 jogos fictícios
    ├── app/
    │   └── Main.hs         -- demonstração no terminal
    ├── test/
    │   └── Spec.hs         -- testes (só com base)
    ├── data/               -- ficheiros CSV (Fase 3)
    └── docs/               -- relatório

## Modelo de dados

| Tipo           | O que representa                                            |
|----------------|-------------------------------------------------------------|
| `Posicao`      | GuardaRedes, Defesa, Medio ou Avancado                      |
| `Jogador`      | id, nome, equipa e posição                                  |
| `Equipa`       | nome e lista de jogadores                                   |
| `StatsPartida` | estatísticas de um jogador num jogo                         |
| `StatsEquipa`  | cantos e foras de jogo de uma equipa num jogo               |
| `Fase`         | Quartos, Meias ou Final                                     |
| `Jogo`         | fase, equipas, estatísticas das equipas e dos jogadores     |
| `Torneio`      | equipas e jogos                                             |

Decisões principais:

- O **resultado não é guardado**: é calculado somando os golos dos jogadores,
  para que nunca haja um resultado diferente das estatísticas.
- **Estatísticas derivadas** (totais, percentagens, melhores) são sempre
  calculadas por funções puras e nunca guardadas.
- `Fase` e `Posicao` são **tipos algébricos**, o que impede valores inválidos.
- `StatsPartida` referencia o jogador pelo **id**.

## Funções (Fase 2)

Todas são funções puras. Na Fase 2, as funções recursivas da Fase 1 foram
reescritas com **funções de ordem superior**, `map`, `filter`, folds e
composição. A versão recursiva original está no histórico do Git.

- `Stats`: `somaCampo` (soma qualquer campo de um jogador; recebe o campo
  como argumento), `totalGolos`, `totalAssist`, `totalMinutos`, `contarJogos`,
  `totalPasses` (um `foldr` que acumula tentados e completos),
  `percentagemPasse`, `percentagemEnquadrados`, `percentagemPasseTotal`,
  `procurarJogador`, `pertence`, `melhorPor`, `melhorMarcador`,
  `melhorAssistente`, `todasStats`, `todosJogadores`
- `Torneio`: `golosEquipa`, `golosCasa`, `golosFora`, `vencedor`, `jogosDaFase`
  (`filter`), `vencedoresDe` (`mapMaybe`), `somaStatsEquipa` (genérica; recebe
  o campo), `cantosEquipa`, `forasDeJogoEquipa`, `jogosDisputados`,
  `totalCantos`, `faseSeguinte`, `campeao`
- `emparelhar` continua recursiva, porque a recursão sobre pares é a forma
  mais natural de a escrever.

- `Ranking`: `rankingPor` (genérico; recebe o campo), `rankingGolos`,
  `rankingAssistencias`, `rankingRemates`, `rankingDesarmes`,
  `precisaoPasse` (`Maybe`, evita dividir por zero), `rankingPrecisaoPasse`
  (com mínimo de passes), `Pesos` e `indiceStats`/`indiceJogador`
  (índice de desempenho com pesos configuráveis), `rankingDestaque`,
  `rankingDestaquePorPosicao`, `jogadorDestaque`, `melhorDoJogo`,
  `formatarRanking`. Os empates são desempatados pelo nome, por isso o
  resultado é sempre o mesmo.
- `Validacao`: `validarStats`, `validarJogo` e `validarTorneio` devolvem
  `Either ErroValidacao a` com o primeiro erro encontrado: jogador
  desconhecido, passes completos > tentados, enquadrados > remates, minutos
  fora de 0 a 120, jogador repetido no mesmo jogo e **jogo empatado**.

## Regra de desempate

O torneio é eliminatório, por isso um jogo não pode acabar empatado.
`vencedor` continua a devolver `Nothing` num empate (o núcleo não inventa um
vencedor) e `validarJogo` rejeita esses jogos com `JogoEmpatado`. Assim, um
jogo empatado nunca chega a ser aceite como dado válido.

## Arquitetura: núcleo puro e IO

Todo o cálculo está em módulos puros (`Stats`, `Torneio`, `Ranking`,
`Validacao`). O `Main` só junta os resultados em texto e imprime. Os
rankings devolvem listas e `formatarRanking` devolve `[String]`, por isso
também se testam sem IO.

## Testes

`test/Spec.hs` tem 75 testes (`cabal test`) sobre os quatro módulos: casos
normais, casos limite (listas vazias, ids inexistentes, 0 passes, 120 e 121
minutos, empates) e casos de erro (cada `ErroValidacao`).

## Próximas fases

- **Fase 2:** concluída: funções com `map`, `filter`, folds e composição;
  rankings; validação com `Either`; testes.
- **Fase 3:** leitura dos dados de ficheiros CSV (`Parsing.hs`), menu no
  terminal, relatório final gravado em ficheiro.
