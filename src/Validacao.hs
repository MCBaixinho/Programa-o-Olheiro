-- | Validacao.hs
-- Validação dos dados com 'Either': cada função devolve 'Left' com o
-- primeiro erro encontrado, ou 'Right' com o próprio valor se estiver tudo bem.
module Validacao
  ( ErroValidacao (..)
  , validarStats
  , validarJogo
  , validarTorneio
  ) where

import Model
import Stats (pertence)
import Torneio (golosCasa, golosFora)

-- | Erros possíveis; o Int é o id do jogador a que o erro diz respeito.
data ErroValidacao
  = IdJogadorRepetido Int    -- ^ o mesmo jogador aparece 2 vezes no mesmo jogo
  | JogadorDesconhecido Int  -- ^ o id não existe nas equipas do jogo
  | PassesInvalidos Int      -- ^ passes completos > passes tentados
  | RematesInvalidos Int     -- ^ remates enquadrados > remates
  | MinutosInvalidos Int     -- ^ minutos fora do intervalo 0 a 120
  | JogoEmpatado Int         -- ^ o Int é o id do jogo; num torneio eliminatório não há empates
  deriving (Show, Eq)

-- | Valida o registo de um jogador num jogo. Recebe os jogadores que podem
-- aparecer no registo. As regras são verificadas por esta ordem.
validarStats :: [Jogador] -> StatsPartida -> Either ErroValidacao StatsPartida
validarStats js s
  | not (pertence i js)                  = Left (JogadorDesconhecido i)
  | spPassesComp s > spPassesTent s      = Left (PassesInvalidos i)
  | spEnquadrados s > spRemates s        = Left (RematesInvalidos i)
  | spMinutos s < 0 || spMinutos s > 120 = Left (MinutosInvalidos i)
  | otherwise                            = Right s
  where
    i = spJogador s

-- | Primeiro id que aparece mais do que uma vez numa lista, se existir.
-- Recursão explícita: percorre a lista e procura o elemento no resto dela.
primeiroRepetido :: [Int] -> Maybe Int
primeiroRepetido []     = Nothing
primeiroRepetido (x:xs)
  | x `elem` xs = Just x
  | otherwise   = primeiroRepetido xs

-- | Valida um jogo: todos os registos têm de ser válidos (para os jogadores
-- das duas equipas), nenhum jogador pode ter dois registos e o jogo não pode
-- terminar empatado (o torneio é eliminatório).
-- 'mapM' aplica 'validarStats' a cada registo e pára no primeiro 'Left'.
validarJogo :: Jogo -> Either ErroValidacao Jogo
validarJogo j = do
  _ <- mapM (validarStats jogadores) registos
  case primeiroRepetido (map spJogador registos) of
    Just i  -> Left (IdJogadorRepetido i)
    Nothing
      | golosCasa j == golosFora j -> Left (JogoEmpatado (jgId j))
      | otherwise                  -> Right j
  where
    jogadores = eJogadores (jgCasa j) ++ eJogadores (jgFora j)
    registos  = jgStats j

-- | Valida o torneio inteiro: todos os jogos têm de ser válidos.
validarTorneio :: Torneio -> Either ErroValidacao Torneio
validarTorneio t = do
  _ <- mapM validarJogo (tJogos t)
  Right t
