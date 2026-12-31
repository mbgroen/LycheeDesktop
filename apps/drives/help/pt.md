# Ajuda das Unidades

## O que vê
<!-- pages: drives -->
À esquerda estão os discos deste Pi. **Unidades ligadas** são os discos USB, pens e cartões de memória que pode retirar ou formatar. **Neste Pi** estão os discos internos ou que o sistema usa. Um disco interno que o sistema não usa também pode ser aberto, mudado de nome e formatado; pode ser pedida a sua palavra-passe e não se pode ejetar. Um disco que o sistema usa só pode ser visto.

À direita, em cima, vê o espaço livre, com os botões **Abrir**, **Mudar o nome…**, **Ejetar**, **Verificar** e **Formatar…**. Quando a unidade tem mais do que uma parte, cada uma tem a sua linha. **Detalhes** mostra a parte técnica: o modelo, o dispositivo, o sistema de ficheiros, a pasta e a divisão do disco.

- **Abrir** mostra os ficheiros.
- **Ejetar** escreve os últimos ficheiros, para poder retirar a unidade em segurança. Faça-o sempre primeiro.
- **Ligar de novo** traz de volta uma unidade que ejetou e que ainda está no Pi.
- Uma unidade encriptada abre com a palavra-passe: escolha **Abrir…**.

## Mudar o nome
**Mudar o nome…** dá outro nome a uma unidade. Os ficheiros ficam. A unidade é fechada por um momento, por isso feche primeiro os ficheiros abertos nela.

Um nome pode ter 11 caracteres com FAT32 e exFAT, e 16 com ext4; com FAT32 fica sempre em maiúsculas.

## Verificar e reparar
**Verificar** procura erros numa unidade, por exemplo quando os ficheiros já não abrem ou quando foi retirada sem a ejetar. Nada muda na unidade. É fechada por um momento, por isso feche primeiro os ficheiros abertos nela. Uma unidade grande pode demorar muitos minutos.

Se houver erros, pode escolher **Reparar…**. Isso já altera a unidade, e os ficheiros danificados podem perder-se: copie primeiro os seus ficheiros para outra unidade, se ainda os conseguir abrir.

- **exFAT**, **FAT32** e **ext4** podem ser verificados e reparados.
- O **NTFS** é do Windows: só o Windows o consegue verificar bem.

## Formatar
**Formatar…** deixa uma unidade vazia e pronta a usar. **Isto apaga tudo na unidade inteira** e não se pode anular, por isso veja primeiro a marca, o tamanho e os nomes.

- **exFAT** funciona no Windows, Mac e Linux: a melhor escolha para a maioria.
- **FAT32** funciona também em aparelhos antigos, mas não com ficheiros maiores do que 4 GB.
- **ext4** é só para Linux: o melhor para uma unidade que fica ligada a este Pi.

## Uma unidade com palavra-passe
Ao formatar, ligue **Encriptar com uma palavra-passe**. Assim, ninguém consegue ler sem a palavra-passe o que guarda na unidade, mesmo que a perca. **Se esquecer a palavra-passe, perde os seus ficheiros**: ninguém a pode recuperar.

Ao ligar a unidade, escolha **Abrir…** e escreva a palavra-passe. **Bloquear** volta a fechá-la, tal como ejetar.

- Uma unidade destas usa ext4 e só abre em Linux, como neste Pi, não no Windows nem num Mac.
- Abrir precisa de até 1 GB de memória. Num Pi com pouca memória pode falhar com uma unidade criada num Pi maior.

## Escrever uma imagem num cartão
**Escrever uma imagem…** põe uma imagem num cartão ou numa pen, por exemplo um sistema para Raspberry Pi que transferiu. **Isto apaga tudo na unidade inteira**. A app Unidades vê primeiro se o ficheiro está bom e se cabe, e só depois pergunta. Escreve a sua palavra-passe e, depois da escrita, tudo é lido de novo e comparado.

Se parar a meio, a unidade não pode ser usada até escrever de novo uma imagem ou a formatar.

- Funciona com .img e .iso, também comprimidos como .xz, .zst, .gz, .bz2 ou .zip.
- Quer definir antes um nome, uma palavra-passe ou o Wi-Fi? O Raspberry Pi Imager faz isso.

## Dividir uma unidade em partições
Uma partição é uma parte de uma unidade que funciona como uma unidade própria. Escolha uma unidade: a figura mostra todas as suas partições e o espaço vazio, do início ao fim. Clique num bloco; por baixo está o que pode fazer com ele. O que vale para toda a unidade está em **Unidade inteira**.

- **Nova partição…** cria uma em espaço vazio. As outras ficam como estão.
- **Remover…** apaga uma partição com tudo o que contém, depois de uma pergunta.
- **Alterar tamanho…** aumenta ou diminui uma partição ext4; os seus ficheiros ficam. Só pode aumentar se houver espaço vazio logo atrás. Copie primeiro os ficheiros importantes para outra unidade.

O Pi não consegue alterar o tamanho de exFAT, FAT32, NTFS nem de partições encriptadas. Nesse caso, copie os ficheiros, remova a partição e crie uma nova.

## A saúde de um disco
Muitos discos vigiam-se a si próprios (SMART). Quando um disco informa algo, vê-o em **Detalhes**, em **Estado de saúde**. Se disser que pode avariar em breve, isso aparece em cima: copie já os ficheiros para outro disco, por exemplo com a aplicação Cópia de segurança. Pens, cartões de memória e algumas caixas USB não informam nada; então essa linha não existe.

## Ao ligar uma unidade
Uma notificação, abrir logo a pasta ou nada: escolhe-se nas Definições, na página **Apps predefinidas**. O botão **Ao ligar uma unidade…**, em baixo à esquerda, leva-o até lá.
