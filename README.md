# Campus Rush

Jogo *idle* (incremental) no estilo AdVenture Capitalist, ambientado em Fortaleza entre 1951 e 1973. O jogador é Edson Queiroz: começa com uma pequena distribuidora de gás, monta o Grupo Edson Queiroz e termina inaugurando a Universidade de Fortaleza (Unifor).

Projeto da disciplina de Computação Gráfica (Unifor). Equipe: João Victor Araújo, Samuel Kopf, Gabriel Rocha e Reynaldo Athayde.

- **Vídeo de gameplay (partida completa):** https://www.youtube.com/watch?v=ycq0x2TW0xs
- **Executável para Windows:** na página de *Releases* deste repositório (`Campus Rush.exe`, não precisa do Godot)
- **Motor:** Godot 4.7 (GL Compatibility), GDScript

## Como jogar

| Ação | Como |
| --- | --- |
| Produzir | Clique no ícone de um negócio; quando a barra enche, o dinheiro entra no caixa |
| Comprar unidades | Botão "Comprar" do card; o seletor no topo compra x1, x10, x100 ou o máximo |
| Desbloquear negócios | Botão "Desbloqueie por" no card bloqueado |
| Gerentes | Aba **Gerentes**: o negócio passa a produzir sozinho, inclusive com o jogo fechado |
| Melhorias | Aba **Melhorias**: multiplicam a receita (organizadas em árvore) |
| Universidade | Aba **Campus**: os 9 requisitos, do terreno à inauguração |
| Notícias | Quando aparecer uma notícia, clique em "Aproveitar!" para um bônus temporário |
| Tela cheia | F11 ou Alt+Enter |
| Rever o tutorial | Botão "?" no canto superior direito |

O jogo termina com a inauguração da Unifor, que mostra a tela final com as estatísticas da partida. Uma partida completa leva cerca de 75 minutos.

## Rodar pelo código-fonte

1. Instale o [Godot 4.7](https://godotengine.org/download).
2. No Godot, clique em **Importar** e escolha o `project.godot` desta pasta.
3. Aperte **F5**.

Para gerar o executável: **Projeto → Exportar → Windows Desktop** (a configuração já está em `export_presets.cfg`; na primeira vez o Godot pede para baixar os modelos de exportação).

## Estrutura do projeto

```
project.godot          configuração do projeto
export_presets.cfg     exportação para Windows
autoload/              código global, carregado o tempo todo
  game_state.gd        estado e regras: economia, heap de produção, melhorias, campus,
                       conquistas, eventos, ganho offline, save e opções
  som.gd               música em camadas e efeitos sonoros
scenes/                as telas do jogo
  title_screen.gd      tela inicial
  options_screen.gd    opções (volumes e tela cheia)
  game_screen.gd       tela principal, painéis, eventos, cenas e tela final
scripts/               dados, componentes e sistemas
  negocios_db.gd       os 7 negócios (custos, receitas, ciclos, gerentes)
  melhorias_db.gd      as 11 melhorias, em árvore
  campus_db.gd         os 9 requisitos da universidade, em grafo
  conquistas_db.gd     as 16 conquistas
  eventos_db.gd        os 8 eventos históricos com bônus
  heap_min.gd          heap mínimo (fila de prioridade)
  business_card.gd     o card de um negócio
  tutorial.gd          o tutorial guiado pelo Edson
  cena_animada.gd      motor das cenas animadas
  roteiros_cenas.gd    roteiros das 8 cenas (falas e ações)
  cenario.gd           cenário vivo de cada fase
  ui_style.gd, modal.gd, toast.gd, tutorial_dim.gdshader   interface
assets/                imagens, fonte, sons e cenários
testes/                testes automáticos (não entram no executável)
ferramentas/           scripts Python que geraram arte, som e o balanceamento
docs/                  GDD, narrativa e storyboard do tutorial
```

Os arquivos terminados em `_db.gd` só guardam dados; as regras ficam no `GameState`; as telas só desenham e reagem aos sinais do `GameState` (`saldo_mudou`, `negocio_mudou`, `fase_mudou`...).

## Estruturas de dados (exigidas pelo GDD)

| Estrutura | Onde | Uso |
| --- | --- | --- |
| Tabela hash (`Dictionary`) | `game_state.gd` | Estado de negócios, melhorias, campus e conquistas, acessado pelo id; é o que vai para o save |
| Árvore | `melhorias_db.gd` | Cada melhoria tem um pai e só é liberada depois dele |
| Grafo acíclico dirigido | `campus_db.gd` | Requisitos da universidade: ordenação topológica (Kahn) e busca em largura ("Falta antes: ...") |
| Heap mínimo | `heap_min.gd` | Agenda o fim de cada ciclo de produção; a cada quadro só o topo é verificado |

Matemática da economia (em `game_state.gd`): preço da próxima unidade `custo_base × 1,15^(qtd−1)`; compra em lote pela soma da progressão geométrica; quantidade máxima comprável por logaritmo; marcos de 25, 50, 100, 200, 300 e 400 unidades dobram a receita.

## Testes

Rodar na pasta do projeto (Godot 4.7 no PATH):

```
godot --headless --script res://testes/teste_estruturas.gd
```

Verifica o heap, o grafo, a árvore e as fórmulas de custo (19 verificações).

```
godot --fixed-fps 30 --script res://testes/robo_partida_completa.gd
```

Um robô joga a partida inteira pela interface, do título à inauguração, com um cursor visível. Foi com ele que o vídeo de gameplay foi gravado (acrescentando `--write-movie partida.avi`). O robô começa um jogo novo; um save existente é copiado antes para `savegame_antes_do_robo.json`.

## Ferramentas

A pasta `ferramentas/` tem os scripts Python (precisam de `numpy`, `scipy`, `Pillow`, `rsvg-convert` e `ffmpeg`) usados no desenvolvimento:

- `gerar_arte.py` e `gerar_arte_fases.py`: personagens secundários, Edson de colete e de terno, objetos das cenas e cenários das Fases 2 e 3, desenhados em SVG no estilo do pacote de arte do grupo.
- `gerar_audio.py`: a trilha (baião em 3 camadas) e os 11 efeitos sonoros, sintetizados do zero.
- `simular_economia.py` e `economia.json`: simulador da partida usado para balancear os preços.

## Créditos

- Arte original do jogo (Edson, cenário de 1951, interface, ícones): pacote de assets da equipe.
- Arte complementar, música e efeitos sonoros: gerados pelos scripts de `ferramentas/`.
- Fonte: Baloo 2 (SIL Open Font License).
- Fatos históricos: GDD da equipe; a ordem e as datas dos negócios da Fase 2 devem ser conferidas na biografia *Edson Queiroz: uma biografia*, de Lira Neto.
