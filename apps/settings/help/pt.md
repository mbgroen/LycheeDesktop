# Ajuda das Definições

## Orientar-se
As Definições começam com a vista geral: este Pi, o que requer atenção (como atualizações ou um disco quase cheio) e como estão agora a rede, o som e o aspeto. Clique numa linha para a alterar.

![A vista geral das Definições](images/overview.png)

- **Escreva o que procura** em *Procurar nas definições*, por exemplo “wifi” ou “palavra-passe”. Enter abre o primeiro resultado. O campo de procura está por cima da lista em todas as páginas.
- O Compass (**Super+Espaço**) também encontra estas páginas: escreva lá a palavra e abra logo a página.
- Clique numa página para a abrir. Todos os grupos ficam à esquerda, e o que está aberto mostra as suas páginas.
- **Vista geral**, no topo da lista, leva-o de volta ao início.

Com o teclado: as setas escolhem uma página, Enter abre-a, **Alt+Esquerda** volta atrás, **Ctrl+F** procura e **F1** abre esta ajuda. O botão **?** abre a ajuda da página onde está.

## Aspeto
<!-- pages: appearance -->
- **Claro ou escuro**: *Automático* é escuro do pôr ao nascer do sol. O local é a cidade do seu fuso horário; um fuso sem cidade é escuro das 20:00 às 7:00.
- **Tema**: colore a barra superior, a Dock, as janelas e as apps, com um fundo a condizer.
- **Tamanho do texto** e **Fundo**: a paisagem do tema ou uma imagem sua da pasta Imagens.
- **Dock**: *Repor as apps padrão* anula as suas alterações. Para adicionar ou remover uma app, clique nela na Dock com o botão direito.
- **Lixo**: escolha se aparece na Dock ou no ambiente de trabalho. Em Ficheiros aparece sempre.

![A página Aspeto](images/appearance.png)

## Os seus temas
**Mudar as cores…** (na página Aspeto) cria um tema seu a partir do atual:

1. Comece pela **Cor do tema**: mova *Cor*, *Intensidade* e *Luminosidade*, ou escreva um código como `#B8304F`. As outras cores acompanham.
2. Ainda não está bem? Clique noutro ponto e mude também essa cor. Deixa de acompanhar. *Dia* e *Noite* mostram as duas paisagens.
3. Escreva um nome e escolha **Guardar como o meu tema**. Aparece junto aos incluídos e é usado logo. Para o mudar depois, escolha de novo *Mudar as cores…* e mantenha o nome.

![Mudar as cores de um tema](images/theme-editor.png)

Para que servem as cores:

- **Cor do tema**: botões e o que está escolhido. O texto branco tem de se ler sobre ela.
- **Tom escuro** e **Tom claro**: texto colorido e o fundo suave atrás dele.
- **Céu**, **Sol** e **Colinas**: a paisagem de dia. À noite, no modo escuro, tem cores próprias, com lua.

A cruz na imagem do tema remove-o.

**Partilhar um tema**: *Guardar o tema num ficheiro* cria um ficheiro que pode dar a alguém. **Adicionar um tema** junta um. Só tem um nome e cores, por isso experimentar é seguro.

## Ecrãs
<!-- pages: screens -->
Escolha a **resolução**, o **tamanho do texto e botões** e a **rotação** de cada ecrã. Com dois ecrãs, arraste-os para onde estão na mesa, escolha o **ecrã principal** (com a barra superior e a Dock) ou **duplique os ecrãs** para mostrarem o mesmo, por exemplo num projetor.

Um ecrã que liga funciona logo, ao lado dos outros e com um tamanho de texto adequado (★). O que muda é **guardado para estes ecrãs**: em casa, no trabalho e com projetor pode ser diferente. Depois de uma mudança pergunta-se se a imagem está boa; sem resposta volta atrás em 15 segundos.

**Super+P**, ou a tecla com um ecrã, alterna entre ecrãs lado a lado, o mesmo em todos, só o outro ecrã e só o do Pi. **Dispor automaticamente** recomeça.

Num Raspberry Pi 4, **4K a 60 imagens por segundo** torna mais fluido um ecrã 4K no primeiro conector HDMI.

## Wi-Fi e rede
<!-- pages: network -->
Em **Redes Wi-Fi próximas** escolhe uma rede: clique nela e escreva a palavra-passe. Um cadeado significa que é precisa uma palavra-passe; a de uma rede *conhecida* o Pi já tem. O **painel rápido** em cima à direita mostra as mesmas redes. Aqui encontra também:

- o **nome** do Pi e o seu **endereço**, com um código que pode ler com o telemóvel;
- as redes Wi-Fi que o Pi conhece: usa-se a primeira da lista que esteja perto; pode esquecê-las ou entrar numa **rede oculta**;
- o **País do Wi-Fi**;
- **O Wi-Fi poupa energia**: desligue se o Wi-Fi falhar;
- um **Endereço fixo**, para um Pi que sirva de servidor. Com um endereço errado só volta a aceder com ecrã e teclado.
- um **endereço próprio**, para um cabo direto a outro computador, e um **servidor proxy**, se a escola ou empresa o pedir.

## VPN
<!-- pages: vpn -->
Com uma VPN o Pi vai à internet pelo servidor de um fornecedor, ou chega à rede do trabalho ou de casa de outro lado. Só uma de cada vez.

Transfira o ficheiro do fornecedor (WireGuard, `.conf`, ou OpenVPN, `.ovpn`) e clique em **Escolher ficheiro…**. Vem com certificados à parte? Ponha-os na mesma pasta. Depois de a adicionar, clique em **Ligar**; um escudo na barra superior mostra que está ativa. Com WireGuard também pode preencher tudo **À mão…**.

- Os comandos do ficheiro nunca são executados; as Definições dizem quais ignoraram.
- As chaves e a palavra-passe são guardadas de modo que só o sistema as lê. Depois pode apagar o ficheiro.
- Quando todo o tráfego vai pela VPN, nada a contorna enquanto está ligada. Se a ligação cair, o tráfego volta ao caminho normal.
- Com OpenVPN escolhe se todo o tráfego passa por ela ou só o da rede da VPN.
- O que ligou em **Acesso remoto** também é acessível pela VPN. A firewall bloqueia o resto.

## Contas online
<!-- pages: accounts -->
Inicie sessão uma vez, e o **Correio** e o **Calendário** usam a conta. Escolha o tipo em **Adicionar uma conta**:

- **Google**: inicia sessão no navegador. As Definições nunca veem a sua palavra-passe.
- **iCloud**: correio e calendário juntos, com uma palavra-passe específica da app. Crie-a em account.apple.com, em Início de sessão e segurança. A da sua conta Apple não funciona.
- **Nextcloud**: os calendários, com uma palavra-passe de aplicação de Definições → Segurança no seu Nextcloud.
- **Outro correio** e **Outro calendário**: qualquer fornecedor com IMAP ou CalDAV. Os servidores de correio são encontrados sozinhos; para isso só a parte depois do @ vai para a lista do Thunderbird. Não encontrados? Use **Servidores à mão…**.

A palavra-passe é primeiro experimentada, e só por uma ligação segura. Fica no porta-chaves deste Pi, não num ficheiro. Numa conta com ambos pode escolher **Usar no Correio** e **Usar no Calendário**.

Mudou a palavra-passe? Clique em **Nova palavra-passe…**. Remover uma conta tira-a deste Pi; o correio e os compromissos ficam no fornecedor.

A Microsoft (Outlook, Hotmail) não está: pede um início de sessão que o Correio não tem. Leia esse correio no navegador. Os contactos e ficheiros de uma conta não são usados.

## Correio: mensagens por ler e definições
**Por ler** é uma mensagem a negrito com uma linha de cor à frente. Uma mensagem conta como lida assim que a abre. Para a guardar para depois, clique nela com o botão direito e escolha **Marcar como Não lida**.

As definições estão no próprio Correio: clique no botão das três linhas e depois em **Preferências**.

- **Selecionar mensagem seguinte automaticamente** está desligado aqui. Se estiver ligado, o Correio abre sozinho a mensagem mais recente, que conta então como lida.
- **Mostrar antevisão da conversa** mostra as primeiras palavras de cada mensagem na lista.
- **Procurar novas mensagens quando o Geary está fechado** avisa de correio novo também com a janela fechada (Geary é o nome próprio do Correio). O Correio continua então a funcionar e usa alguma memória.
- **Contas**, no mesmo menu, tem a sua assinatura e quanto correio antigo é recebido.

**As imagens de uma mensagem não aparecem?** É de propósito: ao carregá-las, o remetente fica a saber que lê a mensagem. Clique em **Mostrar** se confia no remetente.

## Acesso do exterior
<!-- pages: access -->
- **SSH** e **VNC**: usar este Pi a partir de outro computador, com terminal ou com todo o ambiente de trabalho.
- **Partilhar pastas**: abrir uma pasta deste Pi num Mac ou PC. Escolha primeiro uma **Palavra-passe de partilha** (diferente da de sessão), depois **Escolher uma pasta…** e se os outros só podem ver ou também alterar ficheiros.

Num Mac o Pi aparece no Finder em *Rede*; no Windows escreva `\\` e o nome do Pi na barra de endereços do Explorador.

**O VNC já não liga, ou a sua app de VNC diz que é outro Pi?** A app pode ainda lembrar-se do Pi de antes de uma nova instalação ou de um novo nome. Remova lá o Pi da lista e ligue-se ao nome da página **Rede**. Se não alterou nada, não aceite o aviso.

**Copiar e colar por VNC** funciona nos dois sentidos, se a sua aplicação de VNC partilhar a área de transferência. Se não chegar nada, procure *área de transferência* ou *clipboard* nas definições dessa aplicação. Algumas aplicações mais antigas só passam letras da Europa Ocidental, e nenhum emoji.

![A página Acesso remoto](images/access.png)

## Firewall
<!-- pages: firewall -->
Na página *Acesso do exterior*.

A **firewall** impede outros computadores de se ligarem a este. O que ligar em **Acesso remoto** (SSH, VNC, pastas partilhadas) continua acessível, tal como impressoras e colunas. Um servidor instalado por si não fica acessível com a firewall ligada. Configurou a sua própria firewall? Então fica como está e o botão não funciona.

## Som
<!-- pages: sound -->
Escolha por onde sai o som e que microfone se usa, regule o volume, o balanço entre esquerda e direita e o volume de cada app enquanto toca. O **Som de alerta** toca ao chegar uma notificação.

![A página Som](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Para adicionar um dispositivo**, ponha-o em modo de emparelhamento (ver o manual) e clique em **Emparelhar** ao lado. Se pedir um código, a pergunta aparece em cima à direita.

Um dispositivo que já tem pode ligar, desligar, renomear ou usar **Esquecer este dispositivo**. Para o voltar a usar, emparelhe-o de novo.

## Rato e teclado
<!-- pages: input -->
Defina a velocidade do ponteiro e a rapidez do duplo clique, escolha a deslocação natural (como num telemóvel) e troque os botões para canhotos. No teclado: quando e a que velocidade uma tecla premida repete. A **disposição** está em *Idioma e hora*.

Se houver **touchpad**, tem velocidade e deslocação próprias: tocar para clicar (dois dedos: clique direito), tocar e arrastar, como fazer clique direito ao premi-lo, ignorá-lo enquanto escreve e desligá-lo com um rato ligado. Desloque com dois dedos. Aproximar com dois dedos funciona em apps que o permitem, como o navegador; mudar de janela deslizando três ou quatro dedos não é possível.

**As teclas de brilho, som e multimédia** de um teclado funcionam sozinhas e mostram o que mudou. As multimédia controlam o que toca, como a Música ou um vídeo no navegador. A tecla de modo de voo desliga e liga o Wi-Fi e o Bluetooth.

**Copiar e colar** funciona da mesma forma em todo o lado: selecione texto e prima **Ctrl+C** para copiar, **Ctrl+X** para cortar e **Ctrl+V** para colar, ou clique com o botão direito para abrir um menu (com o teclado: a tecla Menu ou Shift+F10). No terminal é **Ctrl+Shift+C** e **Ctrl+Shift+V**. O que copiou mantém-se quando fecha o programa de origem, até copiar outra coisa ou terminar a sessão. Uma palavra-passe não pode ser copiada do seu campo, e o que um gestor de palavras-passe copia não é guardado.

## Atalhos de teclado
<!-- pages: shortcuts -->
Na página *Rato e teclado*.

Clique num atalho e prima as novas teclas. **Esc** cancela e **Retrocesso** desativa o atalho. Use Super, Ctrl ou Alt com outra tecla. Em **Abrir uma app** dá a uma app o seu atalho.

Alguns úteis: **Super+Espaço** abre a Bússola, **Super+D** mostra o ambiente de trabalho, **Super+L** bloqueia o ecrã.

## Impressoras
<!-- pages: printers -->
As impressoras na rede ou por USB são encontradas sozinhas. Clique em **Adicionar impressora…** e depois em **Adicionar** junto da sua. Aqui também imprime uma **Página de teste**, torna-a **Predefinida**, vê a tinta e cancela tarefas.

Não está na lista? Confirme que está ligada, por USB ou na mesma rede do Pi.

## Apps predefinidas
<!-- pages: defaults -->
Escolha que app abre páginas web, correio, música, vídeo, imagens e texto. Em **Um tipo de ficheiro** pode escolher outra app para um género de ficheiro. Os ficheiros RTF abrem no LibreOffice Writer se estiver instalado, e senão em **Editor de texto**.

Por baixo escolhe o que acontece ao ligar uma unidade: uma notificação, abri-la em Ficheiros ou nada. As próprias unidades estão na app **Unidades**: abrir, ejetar, mudar o nome e formatar.

## Notificações
<!-- pages: notifications -->
- **Não incomodar**: sem janelas emergentes nem som. As mensagens esperam no painel rápido em cima à direita.
- **Mostrar no ecrã de bloqueio**: quem vir o ecrã pode ler a app e o título.
- **Apps**: desligue as notificações de uma app. Aparece aqui após a primeira notificação.
- **Números na Dock**: um ícone mostra quantas notificações novas tem a app, até abrir a app ou o painel rápido. O Correio mostra os e-mails por ler, tal como os viu da última vez. Não há números com *Não incomodar*, nem para uma app desligada aqui.

## Pessoas
<!-- pages: users -->
Adicione pessoas, remova-as, mude nomes e palavras-passe e ponha-as em **grupos** que lhes dão direitos extra. Para alterar algo, um administrador clica primeiro em **Desbloquear para alterar** com a sua palavra-passe. Um *administrador* pode alterar todo o Pi; um *utilizador normal* pode usá-lo, mas não mudar as definições.

## Início de sessão
<!-- pages: system -->
Na página *Pessoas*.

Mude a **palavra-passe** e escolha se o Pi a pede no arranque. *Pedir a palavra-passe na mesma* arranca sozinho, mas com o ecrã de bloqueio.

Outra pessoa quer usar o Pi por um momento? Bloqueie o ecrã e escolha **Mudar de pessoa** em baixo à direita. Os seus programas ficam abertos e mais ninguém lhes acede; a música continua até outra pessoa iniciar sessão. No ecrã de início de sessão, escolha o seu nome para continuar onde estava. Antes de reiniciar ou desligar, o Pi diz quem ainda tem a sessão iniciada.

Usa **VNC**? A ligação termina quando a outra pessoa inicia sessão. Ligue-se de novo com o nome de utilizador e a palavra-passe de quem está no ecrã.

## Energia e bloqueio
<!-- pages: power -->
Escolha ao fim de quanto tempo o ecrã se desliga, quando é pedida a palavra-passe e o que faz o **Botão de energia**. Mantê-lo alguns segundos desliga sempre o Pi. **Super+L** bloqueia logo.

Um Pi sem monitor usado por VNC não tem nada a desligar: o ecrã fica ligado e mesmo assim bloqueia à hora escolhida.

Com **Totalmente desligado após encerrar** o Pi quase não gasta energia quando está desligado. Não use com uma placa adicional que precise sempre de corrente.

## Acessibilidade
<!-- pages: accessibility -->
Torna o Pi mais fácil de ver, ouvir e escrever.

- **Visão**: alto contraste, texto maior, um ponteiro maior e uma lupa: prima **Super** (a tecla Windows) e rode. **Menos movimento** desliga as animações.
- **Audição**: o leitor de ecrã Orca lê em voz alta o que alcança com Tab e as setas. É instalado na primeira vez que o liga.
- **Escrita**: um teclado no ecrã; as *teclas presas* deixam premir Shift, Ctrl ou Alt antes da outra tecla em vez de juntas; as *teclas lentas* só contam uma tecla se a mantiver um momento. Com **Sempre com um ecrã tátil** o teclado aparece sozinho.

## Acerca deste Pi
<!-- pages: about -->
O modelo do Pi, a memória e as versões do sistema e do Lychee Desktop. **Abrir o Market** leva-o às atualizações do sistema e das apps.

## Idioma e hora
<!-- pages: region -->
Escolha o **idioma** de menus, datas e números, o **teclado**, o **fuso horário** e o país do Wi-Fi. A data e a hora acertam-se no calendário sob o relógio.

O **Relógio** é de 24 horas (14:30) ou 12 horas (2:30 PM), e o **Primeiro dia da semana** é segunda-feira, sábado ou domingo. *Automático* faz como o idioma. Ambos funcionam logo: na barra superior, no calendário e nos ecrãs de bloqueio e de sessão. O GNOME Calendar também segue as 12 ou 24 horas, mas começa a semana como o idioma.

## Arranque e velocidade
<!-- pages: boot -->
Para o que acontece no arranque do Pi:

- arrancar no ambiente de trabalho ou num ecrã de texto, com imagem ou com texto;
- **Manter os registos após reiniciar**, para descobrir porque o Pi falhou;
- **Arrancou de**: a unidade a partir da qual o Pi funciona agora;
- **Experimentar primeiro**: se o Pi experimenta primeiro o cartão SD, o SSD ou uma unidade USB;
- atualizar o **carregador de arranque**, o programa de arranque do Pi;
- um processador mais rápido (só com boa refrigeração) e hardware adicional como placa de som, recetor de infravermelhos ou módulo de relógio.

A maioria das alterações vale após reiniciar.

## Desempenho
<!-- pages: performance -->
Na página *Arranque e velocidade*.

Veja a temperatura, dê mais corrente aos USB num Pi 5 (só com a fonte oficial de 27 W ou uma de 5 A) ou configure uma ventoinha de caixa.

**Esquecer as alterações ao reiniciar** repõe o Pi como estava a cada reinício, por exemplo numa sala de aula. Tudo o que guardar depois de ativar perde-se no próximo reinício, também documentos e fotografias da pasta pessoal. Ficheiros numa unidade USB ficam. Desative na mesma página; também exige reiniciar.

## Avançado
<!-- pages: advanced risky -->
O que só poucas pessoas precisam. Deixe uma definição como está se não souber o que faz.

A primeira parte é inofensiva: iniciar sessão por um cabo série, os nomes dos adaptadores de rede, arrancar ou instalar pela rede e um televisor antigo. **Arrancar pela rede** só faz algo quando nenhuma unidade tem um sistema.

Em **Pode causar danos** um erro pode custar-lhe o sistema, por isso cada definição diz o que pode correr mal e pergunta mais uma vez. Faça primeiro uma cópia de segurança.

- **Repor o carregador de arranque** ajuda quando o Pi arranca mal depois de uma alteração no seu programa de arranque.
- **Versões de teste (beta)** traz atualizações inacabadas. Não é possível voltar simplesmente às versões antigas.
- **Administrador sem palavra-passe** deixa qualquer programa alterar todo o Pi. Ligar exige a sua palavra-passe; desligar não.
