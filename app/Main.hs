-- | Main.hs
-- Demonstração da Fase 2: o núcleo é puro (Stats, Torneio, Ranking,
-- Validacao); aqui só se transforma o resultado em texto e se imprime.
module Main (main) where

import Data.List (intercalate)
import Data.Maybe (listToMaybe)
import System.IO (hSetEncoding, stdout, utf8)

import DadosTeste
import Model
import Ranking
import Stats
import Torneio
import Validacao

main :: IO ()
main = do
  hSetEncoding stdout utf8   -- para os acentos aparecerem bem (ex.: Windows)
  putStrLn "=== Torneio de 8 Equipas: Estatísticas (Fase 2) ==="

  let jogos     = tJogos torneio
      stats     = todasStats jogos
      jogadores = todosJogadores (tEquipas torneio)
      quartos   = vencedoresDe (jogosDaFase Quartos jogos)

  seccao "Validação dos dados"
  putStrLn (mostraValidacao (validarTorneio torneio))

  seccao "Resultados"
  mapM_ putStrLn (map linhaResultado jogos)

  seccao "Quem passou dos quartos"
  putStrLn (intercalate ", " (map eNome quartos))

  seccao "Emparelhamento das meias (a partir dos vencedores)"
  mapM_ putStrLn [eNome a ++ " vs " ++ eNome b | (a, b) <- emparelhar quartos]

  seccao "Campeão"
  putStrLn (maybe "Sem campeão (final em falta ou empatada)" eNome (campeao torneio))

  seccao "Destaques individuais"
  putStrLn ("Melhor marcador:   " ++ destaque (listToMaybe (rankingGolos stats jogadores)) "golos")
  putStrLn ("Melhor assistente: " ++ destaque (listToMaybe (rankingAssistencias stats jogadores)) "assistências")

  seccao "Top 3 golos"
  mostraTop 3 show (rankingGolos stats jogadores)

  seccao "Top 3 assistências"
  mostraTop 3 show (rankingAssistencias stats jogadores)

  seccao "Top 3 precisão de passe (mínimo 50 passes)"
  mostraTop 3 ((++ "%") . mostraDecimal) (rankingPrecisaoPasse 50 stats jogadores)

  seccao "Top 5 jogadores em destaque (índice de desempenho)"
  mostraTop 5 mostraDecimal (rankingDestaque pesosPadrao stats jogadores)

  seccao "Melhor médio (índice de desempenho)"
  mostraTop 1 mostraDecimal
    (rankingDestaquePorPosicao Medio pesosPadrao stats jogadores)

  seccao "Melhor jogador da final"
  putStrLn (case jogosDaFase Final jogos of
              [final] -> maybe "sem dados" linhaMvp (melhorDoJogo pesosPadrao jogadores final)
              _       -> "sem dados")

  seccao "Ficha de um jogador (id 7)"
  mapM_ putStrLn (fichaJogador 7 jogadores stats)

  seccao "Cantos e foras de jogo por equipa"
  mapM_ putStrLn (map (linhaEquipa jogos) (tEquipas torneio))
  putStrLn ("Total de cantos no torneio: " ++ show (totalCantos jogos))

-- ---------------------------------------------------------------------
-- Apresentação (transforma dados em texto; não calcula nada do domínio)
-- ---------------------------------------------------------------------

seccao :: String -> IO ()
seccao titulo = putStrLn ("\n--- " ++ titulo ++ " ---")

mostraTop :: Int -> (b -> String) -> [(Jogador, b)] -> IO ()
mostraTop n mostra = mapM_ putStrLn . formatarRanking mostra . take n

mostraValidacao :: Either ErroValidacao Torneio -> String
mostraValidacao (Left e)  = "ERRO: " ++ show e
mostraValidacao (Right _) = "Todos os jogos são válidos."

linhaMvp :: (Jogador, Double) -> String
linhaMvp (j, v) = jNome j ++ " (" ++ jEquipa j ++ "): " ++ mostraDecimal v

linhaResultado :: Jogo -> String
linhaResultado j =
  show (jgFase j) ++ ": " ++ eNome (jgCasa j) ++ " " ++ show (golosCasa j)
    ++ "-" ++ show (golosFora j) ++ " " ++ eNome (jgFora j)

destaque :: Maybe (Jogador, Int) -> String -> String
destaque Nothing _       = "sem dados"
destaque (Just (j, n)) o = jNome j ++ " (" ++ jEquipa j ++ ") - " ++ show n ++ " " ++ o

fichaJogador :: Int -> [Jogador] -> [StatsPartida] -> [String]
fichaJogador i js ss =
  case procurarJogador i js of
    Nothing -> ["Jogador " ++ show i ++ " não encontrado"]
    Just j  ->
      [ "Nome:         " ++ jNome j ++ " (" ++ jEquipa j ++ ", " ++ show (jPosicao j) ++ ")"
      , "Jogos:        " ++ show (contarJogos i ss)
      , "Minutos:      " ++ show (totalMinutos i ss)
      , "Golos:        " ++ show (totalGolos i ss)
      , "Assistências: " ++ show (totalAssist i ss)
      , "Passe:        " ++ mostraDecimal (percentagemPasseTotal i ss) ++ "%"
      ]

linhaEquipa :: [Jogo] -> Equipa -> String
linhaEquipa jogos e =
  eNome e ++ ": " ++ plural (jogosDisputados n jogos) "jogo" ++ ", "
    ++ show (cantosEquipa n jogos) ++ " cantos, "
    ++ show (forasDeJogoEquipa n jogos) ++ " foras de jogo"
  where n = eNome e

-- | "1 jogo", "3 jogos".
plural :: Int -> String -> String
plural 1 palavra = "1 " ++ palavra
plural n palavra = show n ++ " " ++ palavra ++ "s"
