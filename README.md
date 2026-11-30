# 🐾 Mel Encontrando Tesouros

Jogo 2D de **ação, aventura e exploração** desenvolvido na **Godot Engine 4.7 (GDScript)** como projeto final da disciplina de **Fundamentos de Desenvolvimento de Jogos Digitais** (*Bacharelado em Sistemas de Informação* — Prof. Fábio Corsini).

Inspirado na proposta pedagógica do artigo **"Geonde? Construindo um Software de Simulação para Prática de Noções de Orientação"** (Vlander Verdade Signoretti — IFSuldeMinas, Campus Machado), o jogo une a temática de caça ao tesouro pirata à prática interativa das **8 direções da Rosa dos Ventos** (*Norte, Nordeste, Leste, Sudeste, Sul, Sudoeste, Oeste e Noroeste*).

---

## 📖 História

Antes de partir, o antigo dono pirata da cachorrinha **Mel** deixa uma carta carinhosa revelando que escondeu **3 ossos preciosos** em uma ilha misteriosa — cada um representando um pedacinho do seu amor.  
Acompanhada por sua fiel **Arara companheira**, Mel navega até a ilha, atravessa os biomas de **Praia**, **Floresta** e **Neve**, enfrenta criaturas selvagens e usa a **Bússola Rosa dos Ventos** para encontrar todos os tesouros e encerrar sua jornada sob o céu noturno estrelado.

---

## ✨ Funcionalidades Principais

- **Fluxo completo com 7 cenas e transições suaves (`Viagem` autoload):**
  `Menu Principal` → `Cutscene Inicial (Carta)` → `Mapa Marítimo` → `Ilha Aberta (3 Biomas)` → `Cutscene Final (Céu Estrelado)` → `Tela de Vitória` / `Game Over`.
- **Exploração orientada pela Rosa dos Ventos (`Geonde?`):**
  - Bússola com pontos cardeais (`N / S / L / O`), leitura em tempo real das **8 direções** e marcação verde (`✓`) de biomas concluídos.
  - Feedback pedagógico ao cavar buracos vazios indicando qual direção seguir para o próximo osso (*"Nada aqui! Tente seguir para Nordeste!"*).
  - **Arara companheira** que circula sobre buracos com osso próximo exibindo `!` dourado.
  - Posição dos **27 buracos** (3 ossos, 9 emboscadas e 15 vazios) sorteada a cada expedição.
- **Sistema de Vidas, Combate e Pontuação:**
  - **3 corações** com invencibilidade piscante, *screen shake* e recuperação via corações espalhados/dropados por inimigos.
  - **Placar ao vivo (`0 pts`):** `+500` por osso, `+150` por macaco, `+100` por inimigo corpo a corpo, `+50` por cura e bônus de `+200 pts` por coração restante na vitória.
  - **Animações completas em pixel art 64×64** (`parado`, caminhada, `correr` em 4 direções, `cavar` com terra voando, `mordida`, `dano` e `triste` cancelável).
- **Menu de Pausa (`Esc`) e Áudio Retrô:** 12 efeitos sonoros em `sons/*.wav` com controle de ligar/desligar som no menu de pausa.

---

## 🎮 Controles

| Ação | Tecla(s) |
| :--- | :--- |
| **Andar / Navegar com o barco** | `W A S D` ou Setas direcionais |
| **Correr** | Segurar `Shift` ou `Z` |
| **Morder (Atacar)** | `X` ou `J` |
| **Cavar buraco** | `Espaço` (próximo a um buraco) |
| **Alternar bioma na Bússola** | `Q` |
| **Avançar diálogos nas Cutscenes** | `Enter`, `Espaço` ou Clique |
| **Pausar / Controle de Som** | `Esc` |

---

## 🚀 Como Executar o Projeto

1. Instale a **Godot Engine 4.7** (disponível em [godotengine.org](https://godotengine.org/)).
2. Clone este repositório:
   ```bash
   git clone https://github.com/rrenanreis-dev/jogo_da_mel.git
   ```
3. Abra a Godot Engine, clique em **Importar** e selecione o arquivo `project.godot` na raiz do repositório.
4. Pressione **F5** para jogar!

---

## 🗂️ Estrutura do Projeto

```text
jogo_da_mel/
├── project.godot          # Configurações do projeto e Autoloads (Viagem, Som)
├── main_menu.tscn         # Menu principal (arte pixel art + controles)
├── cutscene.tscn / .gd    # Cutscene inicial da carta do dono
├── ilhas.tscn             # Mapa marítimo navegável
├── ilha_aberta.tscn       # Ilha principal com Praia, Floresta e Neve
├── cutscene_final.tscn/.gd# Cutscene final da Mel sob o céu noturno estrelado
├── vitoria.tscn           # Tela de vitória com pontuação, tempo e estatísticas
├── game_over.tscn         # Tela de derrota com resumo e recomeçar
├── player.tscn            # Protagonista Mel (16 animações 64x64 + HUD + Câmera)
├── scripts/               # Scripts GDScript (player, viagem, som, hud, bussola, arara, IA)
├── sons/                  # 12 efeitos sonoros retrô (.wav)
└── sprites/               # Spritesheets, cenários e artes em pixel art
```

---

## 👥 Equipe

- **Kamilly Costa** — Game Design, Direção de Arte / Sprites e Animações da Mel, Cutscenes, Documentação (GDD) e Apresentação
- **Renan Reis** — Programação em GDScript, Combate, IA dos Inimigos, Persistência, HUD e Testes

---

## 📚 Referência Base

- **SIGNORETTI, Vlander Verdade.** *Geonde? Construindo um software de simulação para prática de noções de orientação.* IFSuldeMinas – Campus Machado.
