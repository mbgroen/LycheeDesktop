# Ajuda da Loja

## Procurar e instalar apps
<!-- pages: picks all internet office graphics media education programming games tools -->
Na Loja obtém software para o Pi. **Recomendadas** é uma lista curta de boas apps; os grupos à esquerda mostram o resto, e *Procurar apps…* encontra uma app pelo nome ou pelo que faz.

![A Loja com as apps recomendadas](images/recommended.png)

Clique numa app para saber mais e depois em **Instalar**. **Abrir** inicia uma app instalada. Para instalar é preciso ligação à internet.

No topo das **Recomendadas** está a **Aplicação da semana**: uma diferente todas as semanas. Com o botão de um cartão instala ou abre logo uma app.

Pode escolher logo a aplicação seguinte: a Loja faz tudo uma coisa de cada vez. Uma aplicação que ainda espera a sua vez mostra **Em espera**; clique aí para a retirar. A linha em baixo diz o que está a ser feito e quantas esperam; um clique abre a lista, no topo de **Instaladas**. Pode fechar a Loja: continua, e recebe uma notificação quando tudo estiver pronto. Se uma falhar, as outras continuam e o motivo aparece nessa aplicação. Remover e atualizar também vão para a fila; um pacote de um ficheiro pede a sua palavra-passe e pode começar quando a fila terminar.

## Remover uma app
<!-- pages: installed lychee -->
Em **Instaladas** estão as apps que adicionou com a Loja, também as de um ficheiro. Abra uma, clique em **Remover** e depois em **Remover mesmo?** para confirmar. Cada uma indica de onde veio: uma fonte de software, como Debian ou Raspberry Pi, ou um ficheiro.

Em **Do Lychee** estão as apps do próprio Lychee Desktop que pode dispensar: Fotografias, Música, Camera Studio, Pi Lab e Pit Crew. Se removeu uma, ou a desligou na configuração inicial, instale-a aqui de novo. Para isso precisa de uma ligação à Internet. Os seus ficheiros ficam.

## Instalar um pacote de um ficheiro
<!-- pages: file -->
Alguns autores oferecem a sua app como um ficheiro que termina em **.deb**. Faça duplo clique nele em Ficheiros, ou escolha **De um ficheiro** na Loja e depois **Escolher um ficheiro…**.

A Loja mostra primeiro o que contém: o nome, a versão, o autor e o que mais é instalado ou removido. Depois escreva a sua palavra-passe e clique em **Instalar**.

- Um pacote pode mudar tudo no seu Pi, e nem o Debian nem o Lychee o verificaram. Instale só pacotes de autores em quem confia.
- Num site, escolha o ficheiro para **arm64**. Um ficheiro para **amd64** é para um PC normal.
- Para o remover: abra-o em **Instaladas**, ou escolha o ficheiro de novo. Um pacote que não está no menu também aparece aí, com o seu próprio nome.

## Apps do Flathub
O **Flathub** é uma grande coleção de apps, muitas diretamente dos criadores e mais recentes do que as da Debian. Ligue **Mostrar apps do Flathub** para as ver entre as outras, com *Flathub* e o tamanho no cartão. Enquanto não o fizer nem instalar nenhuma, nada é transferido de lá.

- O interruptor está em **Fontes de software**, que aparece quando **Avançado** está ligado.
- Quando o Debian e o Flathub têm a mesma aplicação, ela aparece uma só vez. Abra-a e escolha em **Que versão**. A do Debian vem escolhida e é muitas vezes mais pequena; a do Flathub é muitas vezes mais recente. As duas não partilham as definições.
- A primeira app traz também partes que as apps do Flathub partilham, muitas vezes 1 GB. A Loja diz antes quanto é e se há espaço.
- Abra uma app para ver se o Flathub verificou quem a fez e o que pode usar, como os seus ficheiros ou a Internet.
- As apps são só para si, não para outras pessoas neste Pi, e não pedem palavra-passe.
- Quando remove uma, as definições ficam, a não ser que escolha o contrário. As partes partilhadas de que nenhuma outra app precisa também podem sair.

## Imprimir em 3D com o OrcaSlicer
O **OrcaSlicer** transforma um modelo 3D num ficheiro que a sua impressora entende. Vem do Flathub, por isso só o encontra quando **Mostrar apps do Flathub** está ligado; nessa altura está também entre as apps recomendadas. Os nomes dos botões estão aqui em inglês.

1. Da primeira vez pergunta algo sobre certificados SSL: escolha **Yes**. Depois escolha a região, a impressora (por exemplo *Bambu Lab*) e o filamento. Não precisa do *Bambu Network plug-in*.
2. Em Ficheiros, faça duplo clique num ficheiro STL, 3MF ou STEP e clique em **Slice plate**.
3. Clique na seta ao lado de **Print plate**, escolha **Export plate sliced file** e clique no botão. Guarde o ficheiro numa pen USB. Ponha-a na impressora e escolha o ficheiro no ecrã dela.

- Uma impressora da Bambu Lab lê uma pen em FAT32 ou exFAT. Com a app Unidades pode formatar uma pen assim.
- Enviar diretamente de um Pi para uma impressora da Bambu Lab não é possível: a Bambu Lab exige para isso o Bambu Connect, que ainda não existe para Linux (janeiro de 2027). Use a pen, ou abra o ficheiro num computador com o Bambu Studio.

## Atualizações
<!-- pages: updates -->
Tudo o que pode ser atualizado está aqui: as suas apps, o sistema, o Lychee Desktop e o **carregador de arranque** (o programa de arranque do Pi).

![A página Atualizações](images/updates.png)

- **Atualizar tudo** instala tudo.
- **Instalar atualizações automaticamente** faz isso todos os dias em segundo plano. O carregador de arranque só é atualizado com *Atualizar tudo*.
- Por vezes a Loja pede para **reiniciar o Pi** para terminar.
- Se o Pi esquecer as alterações a cada reinício (Definições → Arranque e velocidade), as atualizações esperam até desativar isso.

## Todos os pacotes
<!-- pages: packages -->
Para quem quiser: ative **Avançado** em baixo à esquerda para procurar em todos os pacotes, também os que não são apps, como bibliotecas e ferramentas para o terminal. No dia a dia não é preciso.

## Fontes de software
<!-- pages: sources -->
Também em **Avançado**: **Fontes de software** mostra de onde vêm o software e as atualizações. As de que o Lychee precisa dizem **Necessário**; as outras podem ser desativadas.

**Opções**, no Debian e no Raspberry Pi, ativa ou desativa partes dessas fontes: software adicional, atualizações intermédias, atualizações de teste e código-fonte. Cada uma diz para que serve. Com **Código-fonte** ativado, `apt source nome` no Terminal obtém o código-fonte de um pacote. O que todos os Pi precisam está sempre ativo.

Alguns criadores têm a sua própria fonte, para que a app deles também receba atualizações:

1. Procure no site do criador como se instala em **Debian** e copie as linhas para o terminal.
2. Escolha **Adicionar uma fonte…**, cole-as e clique em **Verificar**. A Loja só as lê e não executa nada.
3. A Loja mostra de quem é a fonte e quantos pacotes tem. Escreva a sua palavra-passe e clique em **Adicionar**. Depois instale a app pelo nome.

- Quem gere uma fonte pode mudar tudo no seu Pi, também em cada atualização futura. Adicione só fontes de criadores em quem confia.
- **Remover** retira uma fonte que adicionou aqui. O que instalou dela fica, mas deixa de receber atualizações.
