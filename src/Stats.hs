-- | Stats.hs
-- Funções puras sobre as estatísticas individuais dos jogadores.
-- Fase 2: as funções recursivas da Fase 1 foram reescritas com funções de
-- ordem superior, map, filter, folds e composição.
module Stats where

import Data.List (find)
import Model

-- | Junta numa só lista os registos de estatísticas de todos os jogos.
todasStats :: [Jogo] -> [StatsPartida]
todasStats = concatMap jgStats

-- | Só os registos de um jogador (pelo id).
registosDe :: Int -> [StatsPartida] -> [StatsPartida]
registosDe i = filter ((== i) . spJogador)

-- | Soma de um campo (golos, assistências, minutos, ...) de um jogador.
-- Recebe o próprio campo como argumento (função de ordem superior):
-- filtra os registos do jogador, extrai o campo com 'map' e soma.
somaCampo :: (StatsPartida -> Int) -> Int -> [StatsPartida] -> Int
somaCampo campo i = sum . map campo . registosDe i

-- | Total de golos de um jogador.
totalGolos :: Int -> [StatsPartida] -> Int
totalGolos = somaCampo spGolos

-- | Total de assistências de um jogador.
totalAssist :: Int -> [StatsPartida] -> Int
totalAssist = somaCampo spAssist

-- | Total de minutos jogados por um jogador.
totalMinutos :: Int -> [StatsPartida] -> Int
totalMinutos = somaCampo spMinutos

-- | Número de jogos em que o jogador tem registo.
contarJogos :: Int -> [StatsPartida] -> Int
contarJogos i = length . registosDe i

-- | Passes (tentados, completos) de um jogador, num único 'foldr'
-- que acumula os dois totais ao mesmo tempo.
totalPasses :: Int -> [StatsPartida] -> (Int, Int)
totalPasses i = foldr acumula (0, 0) . registosDe i
  where acumula s (t, c) = (spPassesTent s + t, spPassesComp s + c)

-- | Percentagem a partir de (parte, total). Devolve 0 se o total for 0.
percentagem :: Int -> Int -> Double
percentagem _ 0         = 0
percentagem parte total = 100 * fromIntegral parte / fromIntegral total

-- | Percentagem de passes completos num registo.
percentagemPasse :: StatsPartida -> Double
percentagemPasse s = percentagem (spPassesComp s) (spPassesTent s)

-- | Percentagem de remates enquadrados num registo.
percentagemEnquadrados :: StatsPartida -> Double
percentagemEnquadrados s = percentagem (spEnquadrados s) (spRemates s)

-- | Percentagem de passe de um jogador ao longo do torneio.
percentagemPasseTotal :: Int -> [StatsPartida] -> Double
percentagemPasseTotal i ss = percentagem comp tent
  where (tent, comp) = totalPasses i ss

-- | Procura um jogador pelo id.
procurarJogador :: Int -> [Jogador] -> Maybe Jogador
procurarJogador i = find ((== i) . jId)

-- | Verifica se um jogador (pelo id) pertence a uma lista de jogadores.
pertence :: Int -> [Jogador] -> Bool
pertence i = any ((== i) . jId)

-- | Jogador com o valor mais alto de uma medida (golos, assistências, ...).
-- Em caso de empate fica o primeiro da lista. Nothing se a lista for vazia.
melhorPor :: (Int -> [StatsPartida] -> Int) -> [StatsPartida] -> [Jogador]
          -> Maybe (Jogador, Int)
melhorPor _ _ [] = Nothing
melhorPor medida ss js = Just (foldr1 melhor candidatos)
  where
    candidatos = map (\j -> (j, medida (jId j) ss)) js
    melhor a b = if snd a >= snd b then a else b

-- | Melhor marcador.
melhorMarcador :: [StatsPartida] -> [Jogador] -> Maybe (Jogador, Int)
melhorMarcador = melhorPor totalGolos

-- | Melhor assistente.
melhorAssistente :: [StatsPartida] -> [Jogador] -> Maybe (Jogador, Int)
melhorAssistente = melhorPor totalAssist

-- | Todos os jogadores de uma lista de equipas.
todosJogadores :: [Equipa] -> [Jogador]
todosJogadores = concatMap eJogadores
