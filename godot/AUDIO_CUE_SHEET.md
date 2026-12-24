# Áudio — cue sheet da Floresta dos Ecos

## Identidade sonora
A floresta deve soar vazia, antiga e viva: vento distante, folhas úmidas, madeira rangendo, insetos raros e ressonâncias discretas. A trilha não deve competir com sinais de combate.

## Eventos e intenção

| Evento | Intenção | Perfil sugerido | Prioridade |
|---|---|---|---|
| Ambiência da floresta | Espaço e mistério | Camada contínua de vento grave, folhas e textura distante | Alta |
| Passos | Peso e superfície | Variações curtas, discretas e não tonais | Média |
| Pulo / aterrissagem | Peso do corpo | Ataque curto e grave leve, sem exagero | Média |
| Esquiva | Velocidade e precisão | Whoosh curto com transiente suave | Alta |
| Ataque 1 e 2 | Leitura do arco | Dois whooshes distintos, secos e rápidos | Alta |
| Finalizador | Potência | Impacto mais grave, com cauda curta | Alta |
| Acerto confirmado | Confirmação | Estalo orgânico e camada tonal breve | Alta |
| Dano recebido | Perigo | Impacto abafado e breve | Alta |
| Esquiva perfeita | Recompensa | Brilho harmônico curto, reconhecível | Alta |
| Fragmento de memória | Descoberta | Ressonância cristalina e cauda etérea | Alta |
| Guardião desperta | Mudança de estado | Subgrave e textura crescente | Alta |
| Guardião fase 2 | Escalada | Camada rítmica/tonal mais tensa | Alta |
| Chefe derrotado | Alívio e encerramento | Dissolução da tensão e nota sustentada | Alta |
| Interface | Clareza | Cliques suaves, sempre abaixo do combate | Baixa |

## Regras técnicas para Android
- Mixagem estéreo moderada, sem depender de panorâmica para informação de gameplay.
- Ambiência em loop sem emenda audível e com volume abaixo dos efeitos.
- Efeitos curtos devem ter variação suficiente para não cansar.
- Evitar clipping; manter headroom no master.
- Usar compressão/formato compatível com Godot e tamanho de arquivo adequado.
- Sons de alerta de ataque precisam ser distinguíveis da ambiência.
- Todo evento importante deve continuar legível visualmente mesmo com áudio desligado.

## Integração planejada
- Um ponto central de áudio deve controlar volumes de Master, Music, Ambience e SFX.
- Expor chamadas semânticas (ex.: `play_attack`, `play_hit_confirm`, `play_memory_shard`) em vez de espalhar caminhos de arquivos pelos scripts de gameplay.
- Ausência de um asset não pode impedir a inicialização da cena.
- Opções de volume devem ser persistidas; silenciar música não deve silenciar alertas de gameplay.

## Checklist de entrega
1. Arquivo original e licença/origem documentadas.
2. Versão normalizada sem clipping e com loop testado quando aplicável.
3. Nome semântico e evento de gameplay associado.
4. Teste com alto-falante de celular e fones.
5. Confirmação de que a mixagem não mascara telegraphs.
