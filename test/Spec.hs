-- | Spec.hs
-- Testes da Fase 2, só com 'base' (sem bibliotecas externas).
-- Cada teste é um nome e um Bool; o programa termina com erro se algum falhar.
module Main (main) where

import Control.Monad (unless)
import System.Exit (exitFailure)

import DadosTeste
import Model
import Ranking
import Stats
import Torneio
import Validacao

type Teste = (String, Bool)

-- | Registo vazio de um jogador, para construir casos de teste.
registo :: Int -> StatsPartida
registo i = StatsPartida i 90 0 0 0 0 0 0 0 0 0 0

stats :: [StatsPartida]
stats = todasStats (tJogos torneio)

jogadores :: [Jogador]
jogadores = todosJogadores (tEquipas torneio)

-- | Compara dois valores Double com uma pequena tolerância.
quase :: Double -> Double -> Bool
quase a b = abs (a - b) < 1e-9

testesStats :: [Teste]
testesStats =
  [ ("totalGolos: caso normal (Diogo Neves = 4)",   totalGolos 7 stats == 4)
  , ("totalAssist: caso normal (Hugo Ramos = 3)",   totalAssist 8 stats == 3)
  , ("totalMinutos: 3 jogos de 90",                 totalMinutos 7 stats == 270)
  , ("contarJogos: Diogo Neves jogou 3",            contarJogos 7 stats == 3)
  , ("totalGolos: id inexistente dá 0",             totalGolos 999 stats == 0)
  , ("totalGolos: lista vazia dá 0",                totalGolos 7 [] == 0)
  , ("somaCampo: igual a totalGolos",               somaCampo spGolos 7 stats == totalGolos 7 stats)
  , ("totalPasses: soma tentados e completos",      totalPasses 7 stats == (63, 48))
  , ("percentagem: total 0 dá 0 (caso limite)",     percentagem 0 0 == 0)
  , ("percentagem: 1 em 4 = 25",                    quase (percentagem 1 4) 25)
  , ("percentagemPasse: registo sem passes dá 0",   percentagemPasse (registo 1) == 0)
  , ("percentagemPasseTotal: id inexistente dá 0",  percentagemPasseTotal 999 stats == 0)
  , ("procurarJogador: existe",                     fmap jNome (procurarJogador 7 jogadores) == Just "Diogo Neves")
  , ("procurarJogador: não existe",                 procurarJogador 999 jogadores == Nothing)
  , ("pertence: sim e não",                         pertence 1 (eJogadores porto) && not (pertence 4 (eJogadores porto)))
  , ("melhorMarcador: Diogo Neves com 4",           fmap (\(j, n) -> (jNome j, n)) (melhorMarcador stats jogadores) == Just ("Diogo Neves", 4))
  , ("melhorMarcador: lista de jogadores vazia",    melhorMarcador stats [] == Nothing)
  , ("melhorAssistente: empate fica o primeiro",    fmap (jNome . fst) (melhorAssistente stats jogadores) == Just "Miguel Santos")
  , ("todasStats: 7 jogos x 6 registos = 42",       length stats == 42)
  , ("todosJogadores: 8 equipas x 3 = 24",          length jogadores == 24)
  ]

testesTorneio :: [Teste]
testesTorneio =
  [ ("resultado jogo1: 2-1",                  (golosCasa jogo1, golosFora jogo1) == (2, 1))
  , ("resultado jogo2: 3-0",                  (golosCasa jogo2, golosFora jogo2) == (3, 0))
  , ("resultado final: 1-2",                  (golosCasa jogo7, golosFora jogo7) == (1, 2))
  , ("golosEquipa: sem registos dá 0",        golosEquipa porto [] == 0)
  , ("vencedor jogo1: Porto",                 fmap eNome (vencedor jogo1) == Just "Porto")
  , ("vencedor: empate dá Nothing",           vencedor empatado == Nothing)
  , ("jogosDaFase: 4 quartos, 2 meias, 1 final",
       map (length . (`jogosDaFase` tJogos torneio)) [Quartos, Meias, Final] == [4, 2, 1])
  , ("jogosDaFase: lista vazia",              jogosDaFase Final [] == [])
  , ("vencedoresDe quartos",                  map eNome (vencedoresDe (jogosDaFase Quartos (tJogos torneio))) == ["Porto", "Sporting", "Baião", "Braga"])
  , ("vencedoresDe: ignora empates",          vencedoresDe [empatado] == [])
  , ("emparelhar: 4 equipas dão 2 jogos",     length (emparelhar (take 4 equipas)) == 2)
  , ("emparelhar: nº ímpar não deixa jogo incompleto", length (emparelhar (take 3 equipas)) == 1)
  , ("emparelhar: lista vazia",               null (emparelhar []))
  , ("faseSeguinte: Quartos, Meias, Final",   map faseSeguinte [Quartos, Meias, Final] == [Just Meias, Just Final, Nothing])
  , ("campeão: Baião",                        fmap eNome (campeao torneio) == Just "Baião")
  , ("campeão: sem final dá Nothing",         campeao (Torneio equipas (take 6 (tJogos torneio))) == Nothing)
  , ("campeão: final empatada dá Nothing",    campeao (Torneio equipas [empatado { jgFase = Final }]) == Nothing)
  , ("cantosEquipa Sporting = 19",            cantosEquipa "Sporting" (tJogos torneio) == 19)
  , ("forasDeJogoEquipa Baião = 6",           forasDeJogoEquipa "Baião" (tJogos torneio) == 6)
  , ("jogosDisputados Sporting = 3",          jogosDisputados "Sporting" (tJogos torneio) == 3)
  , ("jogosDisputados: equipa inexistente = 0", jogosDisputados "Xpto" (tJogos torneio) == 0)
  , ("totalCantos = 68",                      totalCantos (tJogos torneio) == 68)
  , ("totalCantos: sem jogos = 0",            totalCantos [] == 0)
  ]
  where
    -- jogo sem golos: Porto 0-0 Benfica
    empatado = jogo1 { jgStats = map (\s -> s { spGolos = 0 }) (jgStats jogo1) }

testesRanking :: [Teste]
testesRanking =
  [ ("rankingGolos: primeiro é Diogo Neves",       fmap (jNome . fst) (headMay (rankingGolos stats jogadores)) == Just "Diogo Neves")
  , ("rankingGolos: inclui todos os jogadores",    length (rankingGolos stats jogadores) == 24)
  , ("rankingGolos: ordem decrescente",            decrescente (map snd (rankingGolos stats jogadores)))
  , ("rankingGolos: empates desempatados por nome", take 2 (map (jNome . fst) (drop 1 (rankingGolos stats jogadores))) == ["João Pereira", "Sérgio Pacheco"])
  , ("rankingPor: lista vazia",                    null (rankingPor spGolos stats []))
  , ("precisaoPasse: sem passes dá Nothing",       precisaoPasse [registo 1] (Jogador 1 "X" "Y" Defesa) == Nothing)
  , ("precisaoPasse: Diogo Neves ~ 76.19",         fmap (\p -> quase (fromIntegral (round (p * 100) :: Int) / 100) 76.19) (procurarJogador 7 jogadores >>= precisaoPasse stats) == Just True)
  , ("rankingPrecisaoPasse: mínimo muito alto dá vazio", null (rankingPrecisaoPasse 10000 stats jogadores))
  , ("rankingPrecisaoPasse: primeiro é Hugo Ramos", fmap (jNome . fst) (headMay (rankingPrecisaoPasse 50 stats jogadores)) == Just "Hugo Ramos")
  , ("indiceStats: 1 golo + 1 amarelo = 4",        quase (indiceStats pesosPadrao ((registo 1) { spGolos = 1, spAmarelos = 1 })) 4)
  , ("indiceStats: vermelho penaliza",             indiceStats pesosPadrao ((registo 1) { spVermelhos = 1 }) < 0)
  , ("jogadorDestaque: Diogo Neves (33.0)",        fmap (\(j, v) -> (jNome j, v)) (jogadorDestaque pesosPadrao stats jogadores) == Just ("Diogo Neves", 33))
  , ("jogadorDestaque: sem jogadores dá Nothing",  jogadorDestaque pesosPadrao stats [] == Nothing)
  , ("rankingDestaquePorPosicao: só médios",       all ((== Medio) . jPosicao . fst) (rankingDestaquePorPosicao Medio pesosPadrao stats jogadores))
  , ("melhorDoJogo final: Sérgio Pacheco",         fmap (jNome . fst) (melhorDoJogo pesosPadrao jogadores jogo7) == Just "Sérgio Pacheco")
  , ("melhorDoJogo: jogadores desconhecidos dá Nothing", melhorDoJogo pesosPadrao [] jogo7 == Nothing)
  , ("mostraDecimal: 1 casa decimal",              mostraDecimal 76.19 == "76.2")
  , ("formatarRanking: numera a partir de 1",      take 1 (formatarRanking show [(head jogadores, 3 :: Int)]) == ["1. João Pereira (Porto): 3"])
  ]
  where
    headMay (x:_) = Just x
    headMay []    = Nothing
    decrescente xs = and (zipWith (>=) xs (drop 1 xs))

testesValidacao :: [Teste]
testesValidacao =
  [ ("torneio de teste é válido",              validarTorneio torneio == Right torneio)
  , ("validarStats: registo válido",           validarStats jogadores (registo 1) == Right (registo 1))
  , ("validarStats: jogador desconhecido",     validarStats jogadores (registo 999) == Left (JogadorDesconhecido 999))
  , ("validarStats: passes completos > tentados", validarStats jogadores ((registo 1) { spPassesTent = 5, spPassesComp = 6 }) == Left (PassesInvalidos 1))
  , ("validarStats: passes completos = tentados (limite)", isRight (validarStats jogadores ((registo 1) { spPassesTent = 5, spPassesComp = 5 })))
  , ("validarStats: enquadrados > remates",    validarStats jogadores ((registo 1) { spRemates = 1, spEnquadrados = 2 }) == Left (RematesInvalidos 1))
  , ("validarStats: minutos negativos",        validarStats jogadores ((registo 1) { spMinutos = -1 }) == Left (MinutosInvalidos 1))
  , ("validarStats: 120 minutos é válido (limite)", isRight (validarStats jogadores ((registo 1) { spMinutos = 120 })))
  , ("validarStats: 121 minutos é inválido",   validarStats jogadores ((registo 1) { spMinutos = 121 }) == Left (MinutosInvalidos 1))
  , ("validarJogo: jogador repetido",          validarJogo repetido == Left (IdJogadorRepetido 1))
  , ("validarJogo: jogador de outra equipa",   validarJogo estranho == Left (JogadorDesconhecido 24))
  , ("validarJogo: empate é erro",             validarJogo empatado == Left (JogoEmpatado 1))
  , ("validarTorneio: devolve o primeiro erro", validarTorneio (Torneio equipas [jogo1, repetido, empatado]) == Left (IdJogadorRepetido 1))
  , ("validarTorneio: sem jogos é válido",     isRight (validarTorneio (Torneio equipas [])))
  ]
  where
    repetido = jogo1 { jgStats = registo 1 : jgStats jogo1 }
    estranho = jogo1 { jgStats = registo 24 : drop 1 (jgStats jogo1) }
    empatado = jogo1 { jgStats = map (\s -> s { spGolos = 0 }) (jgStats jogo1) }
    isRight (Right _) = True
    isRight (Left _)  = False

grupos :: [(String, [Teste])]
grupos =
  [ ("Stats",     testesStats)
  , ("Torneio",   testesTorneio)
  , ("Ranking",   testesRanking)
  , ("Validacao", testesValidacao)
  ]

main :: IO ()
main = do
  let falhados = [ (g, n) | (g, ts) <- grupos, (n, ok) <- ts, not ok ]
      total    = sum (map (length . snd) grupos)
  mapM_ (\(g, ts) -> putStrLn (g ++ ": " ++ show (length (filter snd ts)) ++ "/" ++ show (length ts))) grupos
  mapM_ (\(g, n) -> putStrLn ("FALHOU [" ++ g ++ "] " ++ n)) falhados
  putStrLn (show (total - length falhados) ++ "/" ++ show total ++ " testes passaram")
  unless (null falhados) exitFailure
