# Ajuda da Cópia de segurança

## Os meus ficheiros
<!-- pages: home -->
São os seus documentos, imagens, música e as definições das aplicações (a sua pasta pessoal). Ligue uma pen ou um disco USB, clique nele em **Passo 1: escolha um disco** e depois em **Fazer cópia agora**. A cópia vai para a pasta *Lychee backup*; o resto da unidade mantém-se. **Escolher outro disco…** escolhe outro disco.

- Os ficheiros removidos saem também da cópia. Os temporários e o lixo são ignorados.
- **Restaurar…** recupera ficheiros. Os mais recentes no computador mantêm-se e nada é removido.
- Clique em **Ejetar** antes de retirar a unidade.
- Também pode escolher um segundo disco interno. Atenção: se o computador avariar ou for roubado, essa cópia também se perde.

## O computador inteiro
<!-- pages: system -->
Copia tudo para outro disco de onde o computador pode arrancar: o sistema, as suas aplicações e os ficheiros de todos. Use-o para passar para um disco maior ou mais rápido, ou para ter um de reserva.

- Escolha o disco. A marca, o tamanho e o que contém agora ajudam a acertar. **Tudo o que contém é apagado**, por isso é pedida a sua palavra-passe.
- Um disco demasiado pequeno, ou usado pelo sistema, não pode ser escolhido.
- Pode continuar a trabalhar durante a cópia. Se a parar, não é possível arrancar desse disco.
- *Raspberry Pi*: a cópia pode ficar num SSD, numa unidade USB ou num cartão de memória. Em Definições → Arranque e velocidade escolhe o que ele experimenta primeiro.
- *PC ou portátil*: escolha o disco no menu de arranque do próprio computador, muitas vezes com F12, F11, F8 ou Esc. A cópia não muda a ordem de arranque do computador.
- O disco antigo e o novo podem ficar ligados ao mesmo tempo.

## Um computador ou dois
- **Este computador**: a cópia é igual, também o nome, as chaves SSH e as ligações VPN. É o indicado para mudar de disco ou ter um de reserva. Não use os dois ao mesmo tempo.
- **Um segundo**: a cópia recebe uma nova identidade na rede e novas chaves SSH. As ligações VPN mantêm-se mas não arrancam sozinhas, porque uma chave serve muitas vezes só para um computador de cada vez. Dê outro nome ao segundo computador em Definições → Wi-Fi e rede.

A firewall é igual nos dois. Se o computador esquece as alterações a cada reinício (Definições → Arranque e velocidade), desligue isso antes de copiar.

## O que não pode ser copiado
Isto é verificado antes de apagar alguma coisa. Num PC não é possível copiar um sistema

- que arranca com um BIOS antigo em vez de UEFI;
- num disco encriptado, ou dividido com LVM ou RAID;
- que partilha o disco com outras partições, como o Windows, ou que tem as pastas pessoais numa partição própria.

A memória de troca (swap) passa a ser um ficheiro na cópia. O sistema da pen USB ou do DVD de instalação também não pode ser copiado: instale-o primeiro.
