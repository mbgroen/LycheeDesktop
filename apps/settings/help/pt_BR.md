# Ajuda das Configurações

## Orientar-se
As Configurações começam com a vista geral: este Pi, o que requer atenção (como atualizações ou um disco quase cheio) e como estão agora a rede, o som e a aparência. Clique em uma linha para alterá-la.

![A vista geral das Configurações](images/overview.png)

- **Escreva o que procura** em *Procurar nas configurações*, por exemplo “wifi” ou “senha”. Enter abre o primeiro resultado. O campo de busca fica acima da lista em todas as páginas.
- O Compass (**Super+Espaço**) também encontra estas páginas: digite a palavra lá e abra a página na hora.
- Clique em uma página para abri-la. Todos os grupos ficam à esquerda, e o que está aberto mostra suas páginas.
- **Vista geral**, no topo da lista, leva você de volta ao início.

Com o teclado: as setas escolhem uma página, Enter abre-a, **Alt+Esquerda** volta atrás, **Ctrl+F** procura e **F1** abre esta ajuda. O botão **?** abre a ajuda da página onde está.

## Aparência
<!-- pages: appearance -->
- **Claro ou escuro**: *Automático* é escuro do pôr ao nascer do sol. O local é a cidade do seu fuso horário; um fuso sem cidade é escuro das 20:00 às 7:00.
- **Tema**: colore a barra superior, a Dock, as janelas e as apps, com um fundo a condizer.
- **Tamanho do texto** e **Fundo**: a paisagem do tema ou uma imagem sua da pasta Imagens.
- **Dock**: *Repor as apps padrão* cancela as suas alterações. Para adicionar ou remover uma app, clique nela na Dock com o botão direito.
- **Lixeira**: escolha se aparece na Dock ou na área de trabalho. Em Arquivos, ela sempre aparece.

![A página Aparência](images/appearance.png)

## Os seus temas
**Mudar as cores…** (na página Aparência) cria um tema seu a partir do atual:

1. Comece pela **Cor do tema**: mova *Cor*, *Intensidade* e *Luminosidade*, ou escreva um código como `#B8304F`. As outras cores acompanham.
2. Ainda não está bem? Clique noutro ponto e mude também essa cor. Deixa de acompanhar. *Dia* e *Noite* mostram as duas paisagens.
3. Escreva um nome e escolha **Salvar como o meu tema**. Aparece junto aos incluídos e é usado logo. Para o mudar depois, escolha de novo *Mudar as cores…* e mantenha o nome.

![Mudar as cores de um tema](images/theme-editor.png)

Para que servem as cores:

- **Cor do tema**: botões e o que está escolhido. O texto branco tem de se ler sobre ela.
- **Tom escuro** e **Tom claro**: texto colorido e o fundo suave atrás dele.
- **Céu**, **Sol** e **Colinas**: a paisagem de dia. À noite, no modo escuro, tem cores próprias, com lua.

A cruz na imagem do tema remove-o.

**Compartilhar um tema**: *Salvar o tema num arquivo* cria um arquivo que pode dar a alguém. **Adicionar um tema** junta um. Só tem um nome e cores, por isso experimentar é seguro.

## Telas
<!-- pages: screens -->
Escolha a **resolução**, o **tamanho do texto e botões** e a **rotação** de cada tela. Com duas telas, arraste-os para onde estão na mesa, escolha o **tela principal** (com a barra superior e a Dock) ou **duplique as telas** para mostrarem o mesmo, por exemplo num projetor.

Uma tela que conecta funciona logo, ao lado dos outros e com um tamanho de texto adequado (★). O que muda é **salvo para estas telas**: em casa, no trabalho e com projetor pode ser diferente. Depois de uma mudança pergunta-se se a imagem está boa; sem resposta volta atrás em 15 segundos.

**Super+P**, ou a tecla com uma tela, alterna entre telas lado a lado, o mesmo em todos, só o outra tela e só o do Pi. **Dispor automaticamente** recomeça.

Em um Raspberry Pi 4, **4K a 60 imagens por segundo** deixa mais fluida uma tela 4K no primeiro conector HDMI.

## Wi-Fi e rede
<!-- pages: network -->
Em **Redes Wi-Fi próximas** você escolhe uma rede: clique nela e digite a senha. Um cadeado significa que é preciso uma senha; a de uma rede *conhecida* o Pi já tem. O **painel rápido** no canto superior direito mostra as mesmas redes. Aqui você também encontra:

- o **nome** do Pi e o seu **endereço**, com um código que pode ler com o celular;
- as redes Wi-Fi que o Pi conhece: usa-se a primeira da lista que esteja perto; pode esquecê-las ou entrar numa **rede oculta**;
- o **País do Wi-Fi**;
- **O Wi-Fi economiza energia**: desative se o Wi-Fi cair;
- um **Endereço fixo**, para um Pi que sirva de servidor. Com um endereço errado só volta a acessar com tela e teclado.
- um **endereço próprio**, para um cabo direto a outro computador, e um **servidor proxy**, se a escola ou empresa pedir.

## VPN
<!-- pages: vpn -->
Com uma VPN o Pi vai à internet pelo servidor de um fornecedor, ou chega à rede do trabalho ou de casa de outro lado. Só uma de cada vez.

Baixe o arquivo do fornecedor (WireGuard, `.conf`, ou OpenVPN, `.ovpn`) e clique em **Escolher arquivo…**. Vem com certificados à parte? Ponha-os na mesma pasta. Depois de a adicionar, clique em **Conectar**; um escudo na barra superior mostra que está conectada. Com WireGuard também pode preencher tudo **À mão…**.

- Os comandos do arquivo nunca são executados; as Configurações dizem quais ignoraram.
- As chaves e a senha são salvas de modo que só o sistema as lê. Depois pode apagar o arquivo.
- Quando todo o tráfego vai pela VPN, nada a contorna enquanto está ligada. Se a conexão cair, o tráfego volta ao caminho normal.
- Com OpenVPN escolhe se todo o tráfego passa por ela ou só o da rede da VPN.
- O que ligou em **Acesso remoto** também é acessível pela VPN. A firewall bloqueia o resto.

## Contas online
<!-- pages: accounts -->
Entre uma vez, e o **E-mail** e o **Calendário** usam a conta. Escolha o tipo em **Adicionar uma conta**:

- **Google**: você entra no navegador. As Configurações nunca veem sua senha.
- **iCloud**: e-mail e calendário juntos, com uma senha específica de app. Crie-a em account.apple.com, em Início de Sessão e Segurança. A da sua Conta Apple não funciona.
- **Nextcloud**: os calendários, com uma senha de aplicativo de Configurações → Segurança no seu Nextcloud.
- **Outro e-mail** e **Outro calendário**: qualquer provedor com IMAP ou CalDAV. Os servidores de e-mail são encontrados sozinhos; para isso só a parte depois do @ vai para a lista do Thunderbird. Não encontrados? Use **Servidores à mão…**.

A senha é testada primeiro, e só por uma conexão segura. Ela fica no chaveiro deste Pi, não em um arquivo. Em uma conta com os dois você pode escolher **Usar no E-mail** e **Usar no Calendário**.

Mudou a senha? Clique em **Nova senha…**. Remover uma conta a tira deste Pi; seus e-mails e compromissos ficam no provedor.

A Microsoft (Outlook, Hotmail) não está: ela pede um login que o E-mail não tem. Leia esses e-mails no navegador. Os contatos e arquivos de uma conta não são usados.

## E-mail: mensagens não lidas e configurações
**Ainda não lida** é uma mensagem em negrito com uma linha colorida na frente. Uma mensagem conta como lida assim que você a abre. Para deixá-la para depois, clique nela com o botão direito e escolha **Marcar como não lida**.

As configurações ficam no próprio E-mail: clique no botão das três linhas e depois em **Preferências**.

- **Selecionar automaticamente a próxima mensagem** está desligado aqui. Se estiver ligado, o E-mail abre sozinho a mensagem mais recente, que então conta como lida.
- **Exibir visualização de conversa** mostra as primeiras palavras de cada mensagem na lista.
- **Monitorar por um novo e-mail quando fechado** avisa de mensagens novas também com a janela fechada. O E-mail continua então funcionando e usa um pouco de memória.
- **Contas**, no mesmo menu, tem sua assinatura e quanto e-mail antigo é baixado.

**As imagens de uma mensagem não aparecem?** É de propósito: ao carregá-las, o remetente fica sabendo que você lê a mensagem. Clique em **Mostrar** se confia no remetente.

## Acesso de fora
<!-- pages: access -->
- **SSH** e **VNC**: usar este Pi a partir de outro computador, com terminal ou com todo a área de trabalho.
- **Compartilhar pastas**: abrir uma pasta deste Pi num Mac ou PC. Escolha primeiro uma **Senha de compartilha** (diferente da de sessão), depois **Escolher uma pasta…** e se os outros só podem ver ou também alterar arquivos.

Num Mac o Pi aparece no Finder em *Rede*; no Windows escreva `\\` e o nome do Pi na barra de endereços do Explorador.

**O VNC não conecta mais, ou seu app de VNC diz que é outro Pi?** O app pode ainda se lembrar do Pi de antes de uma nova instalação ou de um novo nome. Remova o Pi da lista do app e conecte-se ao nome da página **Rede**. Se você não mudou nada, não aceite o aviso.

**Copiar e colar por VNC** funciona nos dois sentidos, se o seu aplicativo de VNC compartilhar a área de transferência. Se não chegar nada, procure *área de transferência* ou *clipboard* nas configurações desse aplicativo. Alguns aplicativos mais antigos só passam letras da Europa Ocidental, e nenhum emoji.

![A página Acesso remoto](images/access.png)

## Firewall
<!-- pages: firewall -->
Na página *Acesso de fora*.

A **firewall** impede outros computadores de se conectarem a este. O que conectar em **Acesso remoto** (SSH, VNC, pastas compartilhadas) continua acessível, tal como impressoras e caixas de som. Um servidor instalado por si não fica acessível com a firewall ligada. Configurou a sua própria firewall? Então fica como está e o botão não funciona.

## Som
<!-- pages: sound -->
Escolha por onde sai o som e que microfone se usa, regule o volume, o balanço entre esquerda e direita e o volume de cada app enquanto toca. O **Som de alerta** toca ao chegar uma notificação.

![A página Som](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Para adicionar um dispositivo**, ponha-o em modo de pareamento (ver o manual) e clique em **Parear** ao lado. Se pedir um código, a pergunta aparece em cima à direita.

Um dispositivo que já tem pode ligar, desligar, renomear ou usar **Esquecer este dispositivo**. Para o voltar a usar, pareie-o de novo.

## Mouse e teclado
<!-- pages: input -->
Defina a velocidade do ponteiro e a rapidez do duplo clique, escolha a rolagem natural (como num celular) e troque os botões para canhotos. No teclado: quando e a que velocidade uma tecla pressionada repete. A **disposição** está em *Idioma e hora*.

Se houver **touchpad**, tem velocidade e rolagem próprias: tocar para clicar (dois dedos: clique direito), tocar e arrastar, como fazer clique direito ao pressioná-lo, ignorá-lo enquanto escreve e desligá-lo com um mouse ligado. Role com dois dedos. Aproximar com dois dedos funciona em apps que o permitem, como o navegador; mudar de janela deslizando três ou quatro dedos não é possível.

**As teclas de brilho, som e multimídia** de um teclado funcionam sozinhas e mostram o que mudou. As multimídia controlam o que toca, como a Música ou um vídeo no navegador. A tecla de modo de voo desliga e liga o Wi-Fi e o Bluetooth.

**Copiar e colar** funciona do mesmo jeito em todo lugar: selecione o texto e pressione **Ctrl+C** para copiar, **Ctrl+X** para recortar e **Ctrl+V** para colar, ou clique com o botão direito para abrir um menu (com o teclado: a tecla Menu ou Shift+F10). No terminal é **Ctrl+Shift+C** e **Ctrl+Shift+V**. O que você copiou continua lá quando você fecha o programa de origem, até copiar outra coisa ou encerrar a sessão. Uma senha não pode ser copiada do seu campo, e o que um gerenciador de senhas copia não é guardado.

## Atalhos de teclado
<!-- pages: shortcuts -->
Na página *Mouse e teclado*.

Clique num atalho e pressione as novas teclas. **Esc** cancela e **Retrocesso** desativa o atalho. Use Super, Ctrl ou Alt com outra tecla. Em **Abrir uma app** dá a uma app o seu atalho.

Alguns úteis: **Super+Espaço** abre a Bússola, **Super+D** mostra a área de trabalho, **Super+L** bloqueia a tela.

## Impressoras
<!-- pages: printers -->
As impressoras na rede ou por USB são encontradas sozinhas. Clique em **Adicionar impressora…** e depois em **Adicionar** junto da sua. Aqui também imprime uma **Página de teste**, torna-a **Padrão**, vê a tinta e cancela tarefas.

Não está na lista? Verifique se está ligada, por USB ou na mesma rede do Pi.

## Apps padrão
<!-- pages: defaults -->
Escolha que app abre páginas web, e-mail, música, vídeo, imagens e texto. Em **Um tipo de arquivo** pode escolher outra app para um género de arquivo. Arquivos RTF abrem no LibreOffice Writer se ele estiver instalado, e senão em **Editor de texto**.

Abaixo você escolhe o que acontece ao conectar uma unidade: uma notificação, abri-la em Arquivos ou nada. As próprias unidades estão no app **Unidades**: abrir, ejetar, renomear e formatar.

## Notificações
<!-- pages: notifications -->
- **Não incomodar**: sem janelas emergentes nem som. As mensagens esperam no painel rápido em cima à direita.
- **Mostrar na tela de bloqueio**: quem vir a tela pode ler a app e o título.
- **Apps**: desligue as notificações de uma app. Aparece aqui após a primeira notificação.
- **Números na Dock**: um ícone mostra quantas notificações novas a app tem, até você abrir a app ou o painel rápido. O E-mail mostra os e-mails não lidos, como os viu da última vez. Não há números com *Não incomodar*, nem para uma app desligada aqui.

## Pessoas
<!-- pages: users -->
Adicione pessoas, remova-as, mude nomes e senhas e ponha-as em **grupos** que lhes dão direitos extra. Para alterar algo, um administrador clica primeiro em **Desbloquear para alterar** com a sua senha. Um *administrador* pode alterar todo o Pi; um *usuário normal* pode usá-lo, mas não mudar as configurações.

## Início de sessão
<!-- pages: system -->
Na página *Pessoas*.

Mude a **senha** e escolha se o Pi a pede na inicialização. *Pedir a senha na mesma* inicia sozinho, mas com a tela de bloqueio.

Outra pessoa quer usar o Pi por um momento? Bloqueie a tela e escolha **Trocar de pessoa** embaixo, à direita. Seus programas continuam abertos e ninguém mais tem acesso a eles; a música continua até outra pessoa iniciar a sessão. Na tela de início de sessão, escolha seu nome para continuar de onde parou. Antes de reiniciar ou desligar, o Pi diz quem ainda está com a sessão iniciada.

Você usa **VNC**? A conexão termina quando a outra pessoa inicia sessão. Conecte-se de novo com o nome de usuário e a senha de quem está na tela.

## Energia e bloqueio
<!-- pages: power -->
Escolha ao fim de quanto tempo a tela se desliga, quando é pedida a senha e o que faz o **Botão de energia**. Mantê-lo alguns segundos desliga sempre o Pi. **Super+L** bloqueia logo.

Um Pi sem monitor usado por VNC não tem nada a desligar: a tela fica ligado e mesmo assim bloqueia à hora escolhida.

Com **Totalmente desligado após desligar o sistema** o Pi quase não gasta energia quando está desligado. Não use com uma placa adicional que precise sempre de energia.

## Acessibilidade
<!-- pages: accessibility -->
Torna o Pi mais fácil de ver, ouvir e escrever.

- **Visão**: alto contraste, texto maior, um ponteiro maior e uma lupa: pressione **Super** (a tecla Windows) e role. **Menos movimento** desativa as animações.
- **Audição**: o leitor de tela Orca lê em voz alta o que alcança com Tab e as setas. É instalado na primeira vez que o liga.
- **Escrita**: um teclado na tela; as *teclas presas* deixam pressionar Shift, Ctrl ou Alt antes da outra tecla em vez de juntas; as *teclas lentas* só contam uma tecla se a mantiver um momento. Com **Sempre com uma tela sensível ao toque** o teclado aparece sozinho.

## Sobre este Pi
<!-- pages: about -->
O modelo do Pi, a memória e as versões do sistema e do Lychee Desktop. **Abrir o Market** leva você às atualizações do sistema e dos apps.

## Idioma e hora
<!-- pages: region -->
Escolha o **idioma** de menus, datas e números, o **teclado**, o **fuso horário** e o país do Wi-Fi. A data e a hora ajustam-se no calendário sob o relógio.

O **Relógio** é de 24 horas (14:30) ou 12 horas (2:30 PM), e o **Primeiro dia da semana** é segunda-feira, sábado ou domingo. *Automático* faz como o idioma. Ambos funcionam logo: na barra superior, no calendário e nas telas de bloqueio e de sessão. O GNOME Calendar também segue as 12 ou 24 horas, mas começa a semana como o idioma.

## Início e velocidade
<!-- pages: boot -->
Para o que acontece na inicialização do Pi:

- iniciar na área de trabalho ou num tela de texto, com imagem ou com texto;
- **Manter os registros após reiniciar**, para descobrir por que o Pi travou;
- **Iniciado de**: a unidade da qual o Pi está funcionando agora;
- **Experimentar primeiro**: se o Pi experimenta primeiro o cartão SD, o SSD ou uma unidade USB;
- atualizar o **bootloader**, o programa de inicialização do Pi;
- um processador mais rápido (só com boa refrigeração) e hardware adicional como placa de som, recetor de infravermelho ou módulo de relógio.

A maioria das alterações vale após reiniciar.

## Desempenho
<!-- pages: performance -->
Na página *Início e velocidade*.

Veja a temperatura, dê mais corrente aos USB num Pi 5 (só com a fonte oficial de 27 W ou uma de 5 A) ou configure uma ventoinha de caixa.

**Esquecer as alterações ao reiniciar** repõe o Pi como estava a cada reinício, por exemplo numa sala de aula. Tudo o que salvar depois de ativar é perdido no próximo reinício, também documentos e fotos da pasta pessoal. Arquivos numa unidade USB ficam. Desative na mesma página; também exige reiniciar.

## Avançado
<!-- pages: advanced risky -->
O que só poucas pessoas precisam. Deixe uma configuração como está se não souber o que ela faz.

A primeira parte é inofensiva: entrar por um cabo serial, os nomes dos adaptadores de rede, iniciar ou instalar pela rede e uma televisão antiga. **Iniciar pela rede** só faz algo quando nenhuma unidade tem um sistema.

Em **Pode causar danos** um erro pode custar o sistema, por isso cada configuração diz o que pode dar errado e pergunta mais uma vez. Faça antes um backup.

- **Redefinir o bootloader** ajuda quando o Pi inicia mal depois de uma mudança no programa de inicialização.
- **Versões de teste (beta)** traz atualizações inacabadas. Não dá para simplesmente voltar às versões antigas.
- **Administrador sem senha** deixa qualquer programa mudar o Pi inteiro. Ativar exige sua senha; desativar não.
