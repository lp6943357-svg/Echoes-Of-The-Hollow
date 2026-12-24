# ECHOES OF THE HOLLOW — Godot Android

Este é o início da versão nativa em **Godot 4**, com orientação horizontal (landscape) e renderizador Compatibility para ampliar a cobertura de aparelhos Android.

## Abrir o projeto
1. Instale Godot 4.4 ou superior.
2. No Project Manager, escolha **Import**.
3. Selecione a pasta `godot/` deste repositório e abra `project.godot`.
4. Pressione F6/F5 para executar a cena principal.

## Controles
- Teclado: A/D ou setas para mover; Espaço/W para pular (soltar antes reduz a altura); J para atacar; Shift para esquivar.
- Tela touch: botões na parte inferior da tela para mover, pular, atacar e esquivar. Segurar e soltar PULAR controla a altura do salto.
- Botão de pausa no canto superior direito: continuar ou reiniciar a região.
- Ecos curativos opcionais aparecem pelo caminho; recolha-os para recuperar um ponto de vida.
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
- O marco é salvo localmente em `user://echoes_save.cfg` pelo sistema `ConfigFile` da Godot.
- Ao perder toda a vida, o protagonista retorna ao último marco com a vida restaurada.
- O salvamento é local ao dispositivo; ainda não há sincronização em nuvem.


## Sensação de movimento

- Aceleração e desaceleração próprias para chão e ar, com resposta rápida sem parecer rígida.
- Buffer de pulo e tolerância curta após sair de uma plataforma (coyote time).
- Pulo de altura variável: solte o comando durante a subida para encurtar o salto, inclusive no touch.
- Esquiva rápida com breve janela de invulnerabilidade e intervalo entre usos.
- A referência é a sensação responsiva de controle de jogos de ação 2D; identidade, personagens e arte permanecem originais.
