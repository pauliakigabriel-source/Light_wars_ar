# LIGHT WARS AR — migração para Godot

**Versão 0.4: protótipo de câmera em primeira pessoa, cura e colete. Ainda não é o jogo completo.**

## Objetivos
- Android; partidas de até 8 jogadores.
- Multiplayer pela internet.
- Modo presencial com arena de realidade aumentada compartilhada no mesmo espaço.
- Gráficos otimizados para celulares intermediários.
- Modos futuros: todos contra todos, equipes 4v4, sobrevivência e treino com bots.

## Incluído nesta base
- Projeto Godot 4.x com renderizador Compatibility.
- Arena 3D simples com obstáculos.
- Menu para criar sala ou conectar por IP e estrutura ENet inicial para até 8 jogadores.
- Personagem com câmera em primeira pessoa e controle de visão por arrasto na tela.
- Controles touch para movimentar, pular, atirar e pegar itens.
- Combate hitscan inicial com dano de 25 pontos e intervalo entre disparos.
- Vida de 100 HP e colete de até 100 pontos.
- Itens de cura: recuperam até 35 HP por coleta.
- Itens de colete: adicionam até 50 pontos de proteção por coleta.
- O colete absorve o dano antes de reduzir a vida.
- Itens posicionados na arena: esferas verdes de cura e caixas azuis de colete.

## Como coletar itens
1. Aproxime-se do item.
2. Aponte a câmera para ele.
3. Toque em PEGAR.
4. A cura só é coletada se a vida estiver abaixo de 100; o colete só é coletado se estiver abaixo de 100.

## Ainda não implementado ou validado
- ARCore, detecção de superfícies e âncoras compartilhadas.
- Servidor/relay público, matchmaking e salas pela internet.
- Respawn, diferentes armas, efeitos visuais, escudo separado, equipes, ranking e bots.
- Animações, modelo de braços/arma em primeira pessoa, áudio e interface final.
- Teste real de sintaxe/execução no Godot e teste multiplayer com vários aparelhos.

## Abrir no Android
1. Instale o Godot Engine Android Editor.
2. Baixe o repositório como ZIP e extraia no aparelho.
3. Importe o arquivo project.godot no Godot.
4. Execute a cena principal.
5. Para teste ENet, use dois aparelhos na mesma rede Wi-Fi: um cria a sala e o outro informa o IP local do host.

## Limites conhecidos
ENet nesta versão é uma base de teste em rede local. O botão de host não publica uma sala na internet. Para partidas públicas serão necessários servidor dedicado ou relay, matchmaking, autenticação e tratamento de NAT/firewall.
A integração Android/ARCore ainda precisa ser validada. Esta versão não tem AR funcional nem APK de produção.

## Próximas etapas
1. Validar câmera, controles e coleta no Godot Android Editor.
2. Corrigir erros encontrados nos testes.
3. Implementar respawn, modelos de arma e efeitos de combate.
4. Criar infraestrutura online pública.
5. Integrar ARCore e alinhamento compartilhado da arena.
6. Otimizar e gerar APK de testes.
