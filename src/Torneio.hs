-- | Torneio.hs
-- Lógica do torneio: resultados, vencedores, fases e estatísticas de equipa
-- (cantos e foras de jogo).
-- Fase 2: funções reescritas com HOF, map, filter, folds e composição.
-- 'emparelhar' mantém-se recursiva (recursão natural sobre pares).
module Torneio where

import Data.Maybe (mapMaybe)
import Model
import Stats (pertence)

-- | Golos marcados por uma equipa num jogo, somando os golos dos seus
-- jogadores nos registos do jogo.
golosEquipa :: Equipa -> [StatsPartida] -> Int
golosEquipa e = sum . map spGolos . filter (\s -> pertence (spJogador s) (eJogadores e))

-- | Golos da equipa da casa.
golosCasa :: Jogo -> Int
golosCasa j = golosEquipa (jgCasa j) (jgStats j)

-- | Golos da equipa de fora.
golosFora :: Jogo -> Int
golosFora j = golosEquipa (jgFora j) (jgStats j)

-- | Vencedor de um jogo; Nothing em caso de empate.
vencedor :: Jogo -> Maybe Equipa
vencedor j
  | golosCasa j > golosFora j = Just (jgCasa j)
  | golosFora j > golosCasa j = Just (jgFora j)
  | otherwise                 = Nothing

-- | Emparelha equipas duas a duas (8 equipas -> 4 jogos).
emparelhar :: [Equipa] -> [(Equipa, Equipa)]
emparelhar (a:b:resto) = (a, b) : emparelhar resto
emparelhar _           = []

-- | Jogos de uma determinada fase.
jogosDaFase :: Fase -> [Jogo] -> [Jogo]
jogosDaFase f = filter ((== f) . jgFase)

-- | Vencedores de uma lista de jogos (os empates são ignorados).
vencedoresDe :: [Jogo] -> [Equipa]
vencedoresDe = mapMaybe vencedor

-- | Fase seguinte, se existir.
faseSeguinte :: Fase -> Maybe Fase
faseSeguinte Quartos = Just Meias
faseSeguinte Meias   = Just Final
faseSeguinte Final   = Nothing

-- | Campeão: vencedor do (único) jogo da final, se existir.
campeao :: Torneio -> Maybe Equipa
campeao t =
  case jogosDaFase Final (tJogos t) of
    [final] -> vencedor final
    _       -> Nothing

-- | Estatísticas de equipa de uma equipa (pelo nome) num jogo, se ela jogou.
statsDe :: String -> Jogo -> Maybe StatsEquipa
statsDe n j
  | eNome (jgCasa j) == n = Just (jgStatsCasa j)
  | eNome (jgFora j) == n = Just (jgStatsFora j)
  | otherwise             = Nothing

-- | Soma de um campo das estatísticas de equipa (cantos, foras de jogo, ...)
-- de uma equipa em todos os jogos. Recebe o campo como argumento (HOF).
somaStatsEquipa :: (StatsEquipa -> Int) -> String -> [Jogo] -> Int
somaStatsEquipa campo n = sum . map campo . mapMaybe (statsDe n)

-- | Total de cantos de uma equipa (pelo nome) em todos os jogos.
cantosEquipa :: String -> [Jogo] -> Int
cantosEquipa = somaStatsEquipa seCantos

-- | Total de foras de jogo de uma equipa (pelo nome) em todos os jogos.
forasDeJogoEquipa :: String -> [Jogo] -> Int
forasDeJogoEquipa = somaStatsEquipa seForasDeJogo

-- | Número de jogos disputados por uma equipa.
jogosDisputados :: String -> [Jogo] -> Int
jogosDisputados n = length . mapMaybe (statsDe n)

-- | Total de cantos no torneio (as duas equipas, todos os jogos).
totalCantos :: [Jogo] -> Int
totalCantos = sum . map (\j -> seCantos (jgStatsCasa j) + seCantos (jgStatsFora j))
