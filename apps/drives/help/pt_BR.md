# Ajuda do Unidades

## O que você vê
<!-- pages: drives -->
À esquerda estão os discos deste Pi. **Unidades conectadas** são os discos USB, pendrives e cartões de memória que você pode retirar ou formatar. **Neste Pi** estão os discos internos ou que o sistema usa. Um disco interno que o sistema não usa também pode ser aberto, renomeado e formatado; sua senha pode ser pedida e não é possível ejetá-lo. Um disco que o sistema usa só pode ser visto.

À direita, no alto, você vê o espaço livre, com os botões **Abrir**, **Renomear…**, **Ejetar**, **Verificar** e **Formatar…**. Quando a unidade tem mais de uma parte, cada uma tem sua linha. **Detalhes** mostra a parte técnica: o modelo, o dispositivo, o sistema de arquivos, a pasta e a divisão do disco.

- **Abrir** mostra os arquivos.
- **Ejetar** grava os últimos arquivos, para você retirar a unidade com segurança. Faça isso sempre antes.
- **Conectar de novo** traz de volta uma unidade que você ejetou e que ainda está no Pi.
- Uma unidade criptografada abre com a senha: escolha **Abrir…**.

## Mudar o nome
**Renomear…** dá outro nome a uma unidade. Os arquivos ficam. A unidade é fechada por um momento, então feche antes os arquivos abertos nela.

Um nome pode ter 11 caracteres com FAT32 e exFAT, e 16 com ext4; com FAT32 fica sempre em maiúsculas.

## Verificar e reparar
**Verificar** procura erros em uma unidade, por exemplo quando os arquivos não abrem mais ou quando ela foi retirada sem ser ejetada. Nada muda na unidade. Ela é fechada por um momento, então feche antes os arquivos abertos nela. Uma unidade grande pode levar muitos minutos.

Se houver erros, você pode escolher **Reparar…**. Isso altera a unidade, e arquivos danificados podem ser perdidos: copie antes seus arquivos para outra unidade, se ainda conseguir abri-los.

- **exFAT**, **FAT32** e **ext4** podem ser verificados e reparados.
- O **NTFS** é do Windows: só o Windows consegue verificá-lo bem.

## Formatar
**Formatar…** deixa uma unidade vazia e pronta para usar. **Isto apaga tudo na unidade inteira** e não pode ser desfeito, então confira antes a marca, o tamanho e os nomes.

- **exFAT** funciona no Windows, Mac e Linux: a melhor escolha para a maioria.
- **FAT32** funciona também em aparelhos antigos, mas não com arquivos maiores que 4 GB.
- **ext4** é só para Linux: o melhor para uma unidade que fica conectada a este Pi.

## Uma unidade com senha
Ao formatar, ative **Criptografar com uma senha**. Assim, ninguém consegue ler sem a senha o que você guarda na unidade, mesmo que você a perca. **Se você esquecer a senha, seus arquivos estarão perdidos**: ninguém pode recuperá-la.

Ao conectar a unidade, escolha **Abrir…** e digite a senha. **Bloquear** a fecha de novo, assim como ejetar.

- Uma unidade assim usa ext4 e só abre no Linux, como neste Pi, não no Windows nem em um Mac.
- Abrir precisa de até 1 GB de memória. Em um Pi com pouca memória pode falhar com uma unidade criada em um Pi maior.

## Gravar uma imagem em um cartão
**Gravar uma imagem…** coloca uma imagem em um cartão ou pendrive, por exemplo um sistema para Raspberry Pi que você baixou. **Isto apaga tudo na unidade inteira**. O app Unidades vê primeiro se o arquivo está bom e se cabe, e só depois pergunta. Você digita sua senha e, depois da gravação, tudo é lido de novo e comparado.

Se você parar no meio, a unidade não pode ser usada até você gravar uma imagem de novo ou formatá-la.

- Funciona com .img e .iso, também compactados como .xz, .zst, .gz, .bz2 ou .zip.
- Quer definir antes um nome, uma senha ou o Wi-Fi? O Raspberry Pi Imager faz isso.

## Dividir uma unidade em partições
Uma partição é uma parte de uma unidade que funciona como uma unidade própria. Escolha uma unidade: a figura mostra todas as suas partições e o espaço vazio, do início ao fim. Clique em um bloco; abaixo está o que você pode fazer com ele. O que vale para toda a unidade está em **Unidade inteira**.

- **Nova partição…** cria uma em espaço vazio. As outras ficam como estão.
- **Remover…** apaga uma partição com tudo o que há nela, depois de uma pergunta.
- **Alterar tamanho…** aumenta ou diminui uma partição ext4; seus arquivos ficam. Ela só pode aumentar se houver espaço vazio logo atrás. Copie antes os arquivos importantes para outra unidade.

O Pi não consegue alterar o tamanho de exFAT, FAT32, NTFS nem de partições criptografadas. Nesse caso, copie os arquivos, remova a partição e crie uma nova.

## A saúde de um disco
Muitos discos se monitoram (SMART). Quando um disco informa algo, você vê em **Detalhes**, em **Estado de saúde**. Se ele disser que pode falhar em breve, isso aparece no alto: copie já seus arquivos para outro disco, por exemplo com o aplicativo Backup. Pendrives, cartões de memória e algumas gavetas USB não informam nada; então essa linha não existe.

## Ao conectar uma unidade
Uma notificação, abrir a pasta na hora ou nada: você escolhe nas Configurações, na página **Apps padrão**. O botão **Ao conectar uma unidade…**, embaixo à esquerda, leva você até lá.
