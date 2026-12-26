# Ajuda do Backup

## Meus arquivos
<!-- pages: home -->
São seus documentos, imagens, músicas e as configurações dos aplicativos (sua pasta pessoal). Conecte um pendrive ou disco USB, clique nele em **Passo 1: escolha um disco** e depois em **Fazer cópia agora**. O backup vai para a pasta *Lychee backup*; o resto da unidade fica. **Escolher outro disco…** escolhe outro disco.

- Os arquivos removidos saem também da cópia. Os temporários e a lixeira são ignorados.
- **Restaurar…** recupera arquivos. Os mais recentes no computador são mantidos e nada é removido.
- Clique em **Ejetar** antes de retirar a unidade.
- Também dá para escolher um segundo disco interno. Atenção: se o computador quebrar ou for roubado, essa cópia também se perde.

## O computador inteiro
<!-- pages: system -->
Copia tudo para outro disco de onde o computador pode iniciar: o sistema, seus aplicativos e os arquivos de todos. Use-o para passar para um disco maior ou mais rápido, ou para ter um de reserva.

- Escolha o disco. A marca, o tamanho e o que contém agora ajudam a acertar. **Tudo o que contém é apagado**, por isso sua senha é solicitada.
- Um disco pequeno demais, ou usado pelo sistema, não pode ser escolhido.
- Você pode continuar trabalhando durante a cópia. Se você a interromper, não é possível iniciar desse disco.
- *Raspberry Pi*: a cópia pode ficar em um SSD, uma unidade USB ou um cartão de memória. Em Configurações → Início e velocidade você escolhe o que ele tenta primeiro.
- *PC ou notebook*: escolha o disco no menu de inicialização do próprio computador, muitas vezes com F12, F11, F8 ou Esc. A cópia não muda a ordem de inicialização do computador.
- O disco antigo e o novo podem ficar conectados ao mesmo tempo.

## Um computador ou dois
- **Este computador**: a cópia é igual, também o nome, as chaves SSH e as conexões VPN. É o indicado para mudar de disco ou ter um de reserva. Não use os dois ao mesmo tempo.
- **Um segundo**: a cópia recebe uma nova identidade na rede e novas chaves SSH. As conexões VPN são mantidas mas não iniciam sozinhas, porque uma chave serve muitas vezes só para um computador por vez. Dê outro nome ao segundo computador em Configurações → Wi-Fi e rede.

O firewall é igual nos dois. Se o computador esquece as alterações a cada reinicialização (Configurações → Início e velocidade), desative isso antes de copiar.

## O que não pode ser copiado
Isto é verificado antes de apagar alguma coisa. Em um PC não é possível copiar um sistema

- que inicia com um BIOS antigo em vez de UEFI;
- em um disco criptografado, ou dividido com LVM ou RAID;
- que compartilha o disco com outras partições, como o Windows, ou que tem as pastas pessoais em uma partição própria.

A memória de troca (swap) passa a ser um arquivo na cópia. O sistema do pendrive ou do DVD de instalação também não pode ser copiado: instale-o primeiro.
