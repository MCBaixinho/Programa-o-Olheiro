module Ranking
  ( totalPor
  , rankingPor
  , rankingGolos
  , rankingAssistencias
  , rankingRemates
  , rankingDesarmes
  , percentagemPasseTotal
  , rankingPrecisaoPasse
  , Pesos (..)
  , pesosPadrao
  , indiceStats
  , indiceJogador
  , rankingDestaque
  , rankingDestaquePorPosicao
  , jogadorDestaque
  , melhorDoJogo
  , formatarRanking
  , mostraDecimal
  ) where

import Data.List   (find, sortBy)
import Data.Maybe  (listToMaybe, mapMaybe)
import Data.Ord    (comparing, Down (..))
import Text.Printf (printf)

import Model

-- Soma um campo das estatísticas para um jogador (o campo é passado como função)
totalPor :: (StatsPartida -> Int) -> [StatsPartida] -> Jogador -> Int
totalPor campo ss j =
  sum . map campo . filter ((== jId j) . spJogador) $ ss

-- Valor decrescente; em caso de empate, por nome (resultado sempre igual)
ordemRanking :: Ord b => (Jogador, b) -> (Jogador, b) -> Ordering
ordemRanking = comparing (Down . snd) <> comparing (jNome . fst)

-- Ranking genérico por qualquer campo inteiro
rankingPor
  :: (StatsPartida -> Int)
  -> [StatsPartida]
  -> [Jogador]
  -> [(Jogador, Int)]
rankingPor campo ss =
  sortBy ordemRanking . map (\j -> (j, totalPor campo ss j))

rankingGolos, rankingAssistencias, rankingRemates, rankingDesarmes
  :: [StatsPartida] -> [Jogador] -> [(Jogador, Int)]
rankingGolos        = rankingPor spGolos
rankingAssistencias = rankingPor spAssist
rankingRemates      = rankingPor spRemates
rankingDesarmes     = rankingPor spDesarmes

-- Nothing se o jogador não tentou passes (evita dividir por zero)
percentagemPasseTotal :: [StatsPartida] -> Jogador -> Maybe Double
percentagemPasseTotal ss j
  | tentados == 0 = Nothing
  | otherwise     = Just (100 * fromIntegral completos / fromIntegral tentados)
  where
    tentados  = totalPor spPassesTent ss j
    completos = totalPor spPassesComp ss j

-- O primeiro argumento é o mínimo de passes tentados para entrar no ranking
-- (evita que 1 passe certo dê 100%)
rankingPrecisaoPasse
  :: Int -> [StatsPartida] -> [Jogador] -> [(Jogador, Double)]
rankingPrecisaoPasse minPasses ss =
  sortBy ordemRanking
    . mapMaybe comPrecisao
    . filter ((>= minPasses) . totalPor spPassesTent ss)
  where
    comPrecisao j = fmap (\p -> (j, p)) (percentagemPasseTotal ss j)

-- Peso de cada ação no índice; valores negativos penalizam
data Pesos = Pesos
  { pGolo       :: Double
  , pAssist     :: Double
  , pEnquadrado :: Double
  , pDesarme    :: Double
  , pAmarelo    :: Double
  , pVermelho   :: Double
  } deriving (Show, Eq)

pesosPadrao :: Pesos
pesosPadrao = Pesos
  { pGolo       = 5
  , pAssist     = 3
  , pEnquadrado = 1
  , pDesarme    = 1
  , pAmarelo    = -1
  , pVermelho   = -3
  }

-- Índice de um registo (um jogador num jogo)
indiceStats :: Pesos -> StatsPartida -> Double
indiceStats w s =
    pGolo w       * fromIntegral (spGolos s)
  + pAssist w     * fromIntegral (spAssist s)
  + pEnquadrado w * fromIntegral (spEnquadrados s)
  + pDesarme w    * fromIntegral (spDesarmes s)
  + pAmarelo w    * fromIntegral (spAmarelos s)
  + pVermelho w   * fromIntegral (spVermelhos s)

-- Índice total de um jogador no torneio (fold sobre os seus registos)
indiceJogador :: Pesos -> [StatsPartida] -> Jogador -> Double
indiceJogador w ss j =
  foldr (\s acc -> indiceStats w s + acc) 0
        (filter ((== jId j) . spJogador) ss)

rankingDestaque :: Pesos -> [StatsPartida] -> [Jogador] -> [(Jogador, Double)]
rankingDestaque w ss =
  sortBy ordemRanking . map (\j -> (j, indiceJogador w ss j))

rankingDestaquePorPosicao
  :: Posicao -> Pesos -> [StatsPartida] -> [Jogador] -> [(Jogador, Double)]
rankingDestaquePorPosicao pos w ss =
  rankingDestaque w ss . filter ((== pos) . jPosicao)

-- Nothing se não houver jogadores
jogadorDestaque :: Pesos -> [StatsPartida] -> [Jogador] -> Maybe (Jogador, Double)
jogadorDestaque w ss = listToMaybe . rankingDestaque w ss

-- Melhor jogador (MVP) de um jogo
melhorDoJogo :: Pesos -> [Jogador] -> Jogo -> Maybe (Jogador, Double)
melhorDoJogo w js jogo =
  listToMaybe
    . sortBy ordemRanking
    . mapMaybe comIndice
    $ jgStats jogo
  where
    comIndice s =
      fmap (\j -> (j, indiceStats w s)) (find ((== spJogador s) . jId) js)

-- Devolve texto; quem imprime é o Main (mantém o IO separado)
formatarRanking :: (b -> String) -> [(Jogador, b)] -> [String]
formatarRanking mostra = zipWith linha [1 :: Int ..]
  where
    linha pos (j, v) =
      show pos ++ ". " ++ jNome j ++ " (" ++ jEquipa j ++ "): " ++ mostra v

mostraDecimal :: Double -> String
mostraDecimal = printf "%.1f"
