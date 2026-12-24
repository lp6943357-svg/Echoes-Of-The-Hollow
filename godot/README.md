# ECHOES OF THE HOLLOW — Godot Android

Este é o início da versão nativa em **Godot 4**, com orientação horizontal (landscape) e renderizador Compatibility para ampliar a cobertura de aparelhos Android.

## Abrir o projeto
1. Instale Godot 4.4 ou superior.
2. No Project Manager, escolha **Import**.
3. Selecione a pasta `godot/` deste repositório e abra `project.godot`.
4. Pressione F6/F5 para executar a cena principal.

## Controles
- Teclado: A/D ou setas para mover; Espaço/W para pular (soltar antes reduz a altura); J para atacar; Shift para esquivar.
- Controle Bluetooth/USB: analógico esquerdo para mover; A para pular; X para atacar; B para esquivar; Start para pausar; direcional digital também movimenta. Os botões seguem o mapeamento padrão de controles Xbox.
- Tela touch: botões ampliados na parte inferior da tela para mover, pular, atacar e esquivar. Segurar e soltar PULAR controla a altura do salto.
- Botão de pausa no canto superior direito: continuar ou reiniciar a região.
- A câmera lateral acompanha o protagonista com suavização e limites do mundo; o personagem fica enquadrado abaixo do centro para enxergar melhor o caminho.
- A Floresta dos Ecos usa três camadas de parallax (montanhas distantes, árvores próximas e névoa), vegetação luminosa, plataformas secretas marcadas por brilho sutil e um altar de pedra no checkpoint.
- Esquivar produz um rastro luminoso; golpes inimigos que acertam causam recuo físico no protagonista e um breve tremor de câmera para reforçar o impacto. O tremor desaparece suavemente e é limpo ao renascer.
- Uma esquiva no instante do bote cria uma janela de contra-ataque: mantém o combo ativo, reduz o tempo até o próximo golpe e exibe “ESQUIVA PERFEITA”.
- Três trechos de espinhos no chão causam dano e empurram o protagonista; salte sobre eles.
- Ecos curativos opcionais aparecem pelo caminho; recolha-os para recuperar um ponto de vida.
- Três plataformas elevadas formam uma rota secreta opcional acima do caminho principal. Explore os desvios para encontrar os fragmentos de memória; cada um revela uma frase da história, atualiza o HUD e permanece coletado no salvamento local entre sessões.
- O combate corpo a corpo tem uma sequência de três golpes: dois cortes rápidos e um finalizador mais forte e de maior alcance. Encadeie os ataques dentro da janela do combo.
- Os Vigias detectam o protagonista, perseguem dentro de uma área limitada e anunciam o bote antes de avançar. O dano acontece durante o bote, dando uma janela para esquivar.
- Após os dois Vigias, enfrente o Guardião da Floresta: chefe com oito pontos de vida, telegraph de ataque e uma segunda fase mais agressiva quando está ferido. O fragmento final só aparece após derrotá-lo.
- O HUD mostra se o marco de memória foi ativado.

## Orientação e tela
- Orientação fixa horizontal (landscape), proporção lógica 16:9.
- Renderização Compatibility para priorizar compatibilidade com aparelhos Android.


## Estado atual
Vertical slice inicial em construção: cenário de teste, protagonista, movimentação, pulo, esquiva, ataque, dois Vigias, chefe de duas fases, HUD e controles touch. Arte e efeitos são provisórios. Ainda não é um APK de distribuição nem uma versão final testada em aparelhos.

## Exportação Android
Configure o Android SDK e o Java/JDK nas Editor Settings do Godot. Para publicar na Google Play, será necessário gerar um AAB assinado com uma chave de release. Nunca envie keystores ou senhas ao GitHub.

## Protótipo anterior
Os arquivos Phaser na raiz foram preservados como referência histórica enquanto a versão Godot é desenvolvida.


## Checkpoint e salvamento

- Um marco de memória é ativado ao alcançar a região central da Floresta dos Ecos.
- O marco é salvo localmente em `user://echoes_save.cfg` pelo sistema `ConfigFile` da Godot, preservando também os fragmentos de memória já coletados.
- Ao perder toda a vida, o protagonista retorna ao último marco com a vida restaurada.
- O salvamento é local ao dispositivo; ainda não há sincronização em nuvem.


## Sensação de movimento

- Aceleração e desaceleração próprias para chão e ar, com resposta rápida sem parecer rígida.
- Pulo ajustado para alcançar a primeira plataforma e encadear os saltos da rota; buffer de pulo e tolerância curta após sair de uma plataforma (coyote time).
- Pulo de altura variável: solte o comando durante a subida para encurtar o salto, inclusive no touch.
- Esquiva rápida com breve janela de invulnerabilidade e intervalo entre usos.
- A referência é a sensação responsiva de controle de jogos de ação 2D; identidade, personagens e arte permanecem originais.


## Verificação automatizada

O workflow do GitHub Actions importa o projeto com Godot 4.5.1, executa a cena principal sem interface e roda testes de fumaça para movimento, câmera, esquiva, combo de três golpes, dano escalável, transição de fase do Guardião, parallax, coleta de memórias, persistência do checkpoint e esquiva perfeita com janela de contra-ataque.


## Organização do estúdio

O projeto segue o modelo de Estúdio Completo, com equipes de gameplay/controles, arte/animação, mundo/narrativa, áudio, QA/Android e direção técnica. As responsabilidades, prioridades e regras de integração estão em [STUDIO.md](STUDIO.md).
