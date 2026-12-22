# LIGHT WARS AR — migração para Godot

**Versão 0.3: primeiro protótipo de combate; ainda não é o jogo completo.**

## Objetivos
- Android; partidas de até 8 jogadores.
- Multiplayer pela internet.
- Modo presencial com arena de realidade aumentada compartilhada no mesmo espaço.
- Gráficos otimizados para celulares intermediários.
- Futuro: todos contra todos, equipes 4v4, sobrevivência, treino com bots, armas, escudo, habilidades e ranking.

## Incluído nesta base
- Projeto Godot 4.x com renderizador Compatibility.
- Cena principal e arena 3D simples com obstáculos.
- Menu para criar sala ou conectar por IP.
- Transporte ENet e estrutura inicial de até 8 participantes.
- Personagem 3D básico com sincronização inicial de posição.
- Controles touch virtuais para movimentação e salto.
- HUD de partida com contador de jogadores (0–8) e botão para sair da sala.
- Tratamento básico de falha de conexão, desconexão do host e saída voluntária.
- Primeiro protótipo de combate hitscan: botão ATIRAR, alcance limitado, intervalo entre disparos e dano de 25 pontos.
- Indicador de vida acima dos jogadores (100 HP); ao chegar a zero, o personagem fica oculto.

## Ainda não implementado ou validado
- ARCore, detecção de superfícies e âncoras.
- Alinhamento de arena AR compartilhada entre aparelhos.
- Servidor/relay público, matchmaking e salas pela internet.
- Respawn, seleção de armas, efeitos de disparo, escudo, equipes, ranking e bots.
- Controles touch finais, arte, áudio e APK de produção.
- Teste real de sintaxe/execução no Godot e teste multiplayer com vários aparelhos.

## Abrir no Android
1. Instale o Godot Engine Android Editor pela página oficial do Godot.
2. Baixe este repositório como ZIP e extraia a pasta no aparelho.
3. Abra o arquivo project.godot no Godot Editor.
4. Execute a cena principal.
5. Para teste ENet, use dois aparelhos na mesma rede Wi-Fi: um cria a sala e o outro informa o IP local do host.
6. Em partida, use o botão ATIRAR para testar o protótipo de dano.

## Limites da rede nesta versão
ENet aqui serve como base para testes em rede local. O botão de host não publica um servidor na internet. Para partidas públicas serão necessários servidor dedicado ou relay, matchmaking, autenticação e tratamento de NAT/firewall.

## Plano de etapas
1. Validar abertura e execução no Godot Android Editor.
2. Testar movimento, sincronização, disparos e dano em dois aparelhos.
3. Implementar respawn, feedback visual e modos de partida.
4. Adicionar infraestrutura online pública (servidor/relay e matchmaking).
5. Integrar ARCore e detecção de planos em aparelhos compatíveis.
6. Implementar sessão/âncoras compartilhadas para AR presencial.
7. Otimizar e gerar APK assinado para testes.

**Risco técnico de AR:** a integração Android/ARCore ainda precisa ser validada para Godot. Esta versão não contém AR funcional nem multiplayer público.
