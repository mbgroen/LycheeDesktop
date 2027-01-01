# Ajuda da Loja

## Procurar e instalar apps
<!-- pages: picks all internet office graphics media education programming games tools -->
Na Loja obtém software para o Pi. **Recomendadas** é uma lista curta de boas apps; os grupos à esquerda mostram o resto, e *Procurar apps…* encontra uma app pelo nome ou pelo que faz.

![A Loja com as apps recomendadas](images/recommended.png)

Clique numa app para saber mais e depois em **Instalar**. **Abrir** inicia uma app instalada. Para instalar é preciso conexão à internet.

No topo das **Recomendadas** está o **App da semana**: um diferente a cada semana. Com o botão de um cartão você instala ou abre um app direto.

Você pode escolher logo o próximo aplicativo: a Loja faz tudo um de cada vez. Um aplicativo que ainda espera a vez mostra **Em espera**; clique ali para tirá-lo. A linha embaixo diz o que está sendo feito e quantos esperam; um clique abre a lista, no topo de **Instaladas**. Você pode fechar a Loja: ela continua, e chega uma notificação quando tudo estiver pronto. Se um falhar, os outros continuam e o motivo aparece nesse aplicativo. Remover e atualizar também entram na fila; um pacote de um arquivo pede sua senha e pode começar quando a fila terminar.

## Remover uma app
<!-- pages: installed lychee -->
Em **Instaladas** estão as apps que adicionou com a Loja, também as de um arquivo. Abra uma, clique em **Remover** e depois em **Remover mesmo?** para confirmar. Cada uma indica de onde veio: uma fonte de software, como Debian ou Raspberry Pi, ou um arquivo.

Em **Do Lychee** estão os apps do próprio Lychee Desktop que você pode dispensar: Fotos, Música, Camera Studio, Pi Lab e Pit Crew. Se você removeu um, ou o desativou na configuração inicial, instale-o aqui de novo. Para isso é preciso uma conexão com a internet. Seus arquivos ficam.

## Instalar um pacote de um arquivo
<!-- pages: file -->
Alguns autores oferecem seu app como um arquivo que termina em **.deb**. Clique duas vezes nele em Arquivos, ou escolha **De um arquivo** na Loja e depois **Escolher um arquivo…**.

A Loja mostra primeiro o que ele contém: o nome, a versão, o autor e o que mais é instalado ou removido. Depois digite a sua senha e clique em **Instalar**.

- Um pacote pode mudar tudo no seu Pi, e nem o Debian nem o Lychee o verificaram. Instale só pacotes de autores em quem você confia.
- Em um site, escolha o arquivo para **arm64**. Um arquivo para **amd64** é para um PC comum.
- Para remover: abra-o em **Instaladas**, ou escolha o arquivo de novo. Um pacote que não está no menu também aparece ali, com seu próprio nome.

## Apps do Flathub
O **Flathub** é uma grande coleção de apps, muitos direto dos criadores e mais novos que os do Debian. Ative **Mostrar apps do Flathub** para vê-los entre os outros, com *Flathub* e o tamanho no cartão. Enquanto você não fizer isso nem instalar nenhum, nada é baixado de lá.

- O interruptor fica em **Fontes de software**, que aparece quando **Avançado** está ligado.
- Quando o Debian e o Flathub têm o mesmo aplicativo, ele aparece uma só vez. Abra-o e escolha em **Qual versão**. O do Debian já vem escolhido e costuma ser menor; o do Flathub costuma ser mais novo. Os dois não compartilham as configurações.
- O primeiro app também traz partes que os apps do Flathub compartilham, muitas vezes 1 GB. A Loja diz antes quanto é e se há espaço.
- Abra um app para ver se o Flathub verificou quem o fez e o que ele pode usar, como seus arquivos ou a internet.
- Os apps são só para você, não para outras pessoas neste Pi, e não pedem senha.
- Quando você remove um, as configurações ficam, a não ser que escolha o contrário. As partes compartilhadas de que nenhum outro app precisa também podem sair.

## Imprimir em 3D com o OrcaSlicer
O **OrcaSlicer** transforma um modelo 3D em um arquivo que a sua impressora entende. Ele vem do Flathub, então você só o encontra quando **Mostrar apps do Flathub** está ativado; aí ele também está entre os apps recomendados. Os nomes dos botões estão aqui em inglês.

1. Na primeira vez ele pergunta algo sobre certificados SSL: escolha **Yes**. Depois escolha a região, a impressora (por exemplo *Bambu Lab*) e o filamento. Você não precisa do *Bambu Network plug-in*.
2. Em Arquivos, clique duas vezes em um arquivo STL, 3MF ou STEP e clique em **Slice plate**.
3. Clique na seta ao lado de **Print plate**, escolha **Export plate sliced file** e clique no botão. Salve o arquivo em um pen drive. Coloque-o na impressora e escolha o arquivo na tela dela.

- Uma impressora da Bambu Lab lê um pen drive em FAT32 ou exFAT. Com o app Unidades você pode formatar um assim.
- Enviar direto de um Pi para uma impressora da Bambu Lab não é possível: a Bambu Lab exige para isso o Bambu Connect, que ainda não existe para Linux (janeiro de 2027). Use o pen drive, ou abra o arquivo em um computador com o Bambu Studio.

## Atualizações
<!-- pages: updates -->
Tudo o que pode ser atualizado está aqui: as suas apps, o sistema, o Lychee Desktop e o **bootloader** (o programa de inicialização do Pi).

![A página Atualizações](images/updates.png)

- **Atualizar tudo** instala tudo.
- **Instalar atualizações automaticamente** faz isso todos os dias em segundo plano. O bootloader só é atualizado com *Atualizar tudo*.
- Por vezes a Loja pede para **reiniciar o Pi** para terminar.
- Se o Pi esquecer as alterações a cada reinício (Configurações → Início e velocidade), as atualizações esperam até desativar isso.

## Todos os pacotes
<!-- pages: packages -->
Para quem quiser: ative **Avançado** em baixo à esquerda para procurar em todos os pacotes, também os que não são apps, como bibliotecas e ferramentas para o terminal. No dia a dia não é preciso.

## Fontes de software
<!-- pages: sources -->
Também em **Avançado**: **Fontes de software** mostra de onde vêm o software e as atualizações. As de que o Lychee precisa dizem **Necessário**; as outras podem ser desativadas.

**Opções**, no Debian e no Raspberry Pi, ativa ou desativa partes dessas fontes: software adicional, atualizações intermediárias, atualizações de teste e código-fonte. Cada uma diz para que serve. Com **Código-fonte** ativado, `apt source nome` no Terminal baixa o código-fonte de um pacote. O que todo Pi precisa está sempre ativo.

Alguns criadores têm sua própria fonte, para que o app deles também receba atualizações:

1. Procure no site do criador como instalar no **Debian** e copie as linhas para o terminal.
2. Escolha **Adicionar uma fonte…**, cole-as e clique em **Verificar**. A Loja só as lê e não executa nada.
3. A Loja mostra de quem é a fonte e quantos pacotes ela tem. Digite sua senha e clique em **Adicionar**. Depois instale o app pelo nome.

- Quem administra uma fonte pode mudar tudo no seu Pi, também em cada atualização futura. Adicione só fontes de criadores em quem você confia.
- **Remover** retira uma fonte que você adicionou aqui. O que você instalou dela fica, mas não recebe mais atualizações.
