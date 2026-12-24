# Arte e animação — pipeline de produção

## Direção visual
Fantasia sombria ilustrada em 2D, com silhuetas legíveis, contraste de valores e luz sobrenatural verde-azulada. O cenário deve parecer antigo, úmido e orgânico; evitar excesso de ruído visual atrás de personagens e elementos interativos.

## Regras de produção
- Composição-base: câmera lateral, mundo 1280×720, orientação horizontal.
- Personagens e inimigos devem manter silhueta reconhecível em escala de tela de celular.
- Separar personagem em camadas quando isso permitir animação independente: corpo, capa, cabeça, arma, efeitos.
- Priorizar spritesheets e atlas com transparência; evitar arquivos enormes e texturas 4K para elementos pequenos.
- Exportar PNG para arte com transparência; usar WebP apenas para fundos/ilustrações estáticas quando a transparência e a compressão forem adequadas.
- Nomear arquivos em snake_case e manter origem/licença/créditos em um README próximo ao asset.
- Não substituir arte funcional por placeholders sem ganho visual comprovado.

## Animação
Estados mínimos do protagonista: idle, run, jump_start, fall, land, attack_1, attack_2, attack_finisher, dodge, hurt, death.
- Movimento deve preservar aceleração e desaceleração responsivas.
- Antecipação curta antes de ataques; recuperação visual clara após golpes.
- Capa, cabelo e acessórios podem ter sobreposição secundária, sem atrasar a leitura do movimento.
- Efeitos de ataque precisam indicar direção e alcance sem ocultar o inimigo.

## Orçamento mobile
- Preferir atlas por personagem/bioma.
- Evitar partículas persistentes em grande quantidade; limitar efeitos simultâneos.
- Usar filtros e shaders com parcimônia no renderer Compatibility.
- Validar legibilidade em 720p e em telas menores; UI nunca deve cobrir o espaço de combate essencial.

## Checklist de entrega
1. Silhueta legível em tamanho real de jogo.
2. Estados de animação com pivô consistente.
3. Sem bordas/halos inesperados na transparência.
4. Atlas otimizado e dimensões documentadas.
5. Créditos/licença registrados.
6. Captura ou GIF de referência e notas de integração.
