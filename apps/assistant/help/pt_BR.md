# Ajuda do Pit Crew

## Perguntar algo
<!-- pages: chat -->
Digite sua pergunta embaixo e pressione Enter; Shift+Enter começa uma nova linha. A resposta aparece enquanto é escrita, e **Parar** a interrompe. À esquerda estão suas conversas. **Nova conversa** (Ctrl+N) começa uma vazia; a lixeira apaga uma, mas os arquivos da sua pasta ficam.

## Permitir algo
<!-- pages: chat -->
O Pit Crew pode criar e alterar arquivos na sua pasta e executar comandos nela. Primeiro ele pergunta e mostra exatamente o que quer fazer.

- **Permitir**: só desta vez.
- **Permitir isto sempre nesta conversa**: aqui ele não pergunta mais, até você clicar em **Voltar a perguntar**.
- **Recusar**: não acontece.

Em caso de dúvida, recuse e pergunte ao Pit Crew para que serve.

## Obter uma chave
<!-- pages: setup -->
Escolha um provedor e clique em **Criar uma chave…**. No site você cria uma conta e uma chave. Copie a chave, cole-a no Pit Crew e clique em **Verificar e salvar**. Nunca dê uma chave a outra pessoa.

- **OpenRouter** é grátis: basta uma conta. Você tem cerca de 50 perguntas por dia, e uma tarefa pode gastar várias. O provedor pode mudar esse número.
- **Anthropic** e **OpenAI** cobram pelo que você usa. Uma assinatura do aplicativo deles não conta para isso.

Um modelo gratuito às vezes está ocupado ou lento; escolha então outro. Alguns só funcionam se você permitir, nas configurações de privacidade do site da OpenRouter, que suas perguntas sejam usadas para melhorá-los.

## O que ele pode ver
<!-- pages: setup -->
O Pit Crew só vê os arquivos da pasta que você escolher, não seus outros arquivos, e não tem internet. O que ele lê é enviado para o provedor. Por isso, mantenha senhas e assuntos privados de outros fora dessa pasta, e guarde uma cópia dos arquivos que você não pode perder.

## Adicionar uma extensão
<!-- pages: extensions -->
Uma extensão permite que o Pit Crew faça algo novo. Clique em **Adicionar uma extensão** e cole o que o site dela informa para outros assistentes: um comando, um endereço web ou um trecho de configurações. Digite a chave se for necessária, escolha o que ela pode fazer e clique em **Verificar e adicionar**. O Pit Crew a inicia uma vez e mostra o que ela sabe fazer. Se isso falhar, nada é salvo.

O interruptor a liga e desliga. Clique em uma extensão para alterá-la ou removê-la. Algumas precisam antes de um programa: para um comando que começa com `npx`, instale o pacote `npm`.

## Adicionar um arquivo de extensão
<!-- pages: extensions -->
Algumas extensões são um arquivo que termina em `.mcpb`. Clique duas vezes nele em Arquivos, ou clique em **Adicionar uma extensão** e depois em **Escolher um arquivo…**. Você vê quem diz tê-la criado e o que ela pode fazer; ninguém verificou isso. Preencha as configurações e clique em **Verificar e adicionar**. Um arquivo mais novo da mesma extensão substitui o antigo e mantém suas configurações.

Se ela precisar do Node, o Pit Crew o instala com um clique. Alguns arquivos são só para Mac ou Windows; nesse caso o Pit Crew avisa. Se uma configuração pedir um arquivo oculto, como uma chave para SSH, digite onde ele está, por exemplo `~/.ssh/id_ed25519`: a extensão só pode ler esse arquivo.

## O que uma extensão pode fazer
<!-- pages: extensions -->
Uma extensão é um programa de outra pessoa, por isso fica isolada. Ela só vê as pastas que você escolhe e só usa a rede se você permitir. As chaves dela ficam no chaveiro. O Pit Crew pergunta antes de usar uma extensão; **Permitir isto sempre nesta conversa** vale então para uma só coisa que a extensão sabe fazer, não para todas.

Uma extensão com um endereço web funciona no computador de outra pessoa, e o que o Pit Crew pede vai para lá. Por isso, adicione apenas uma extensão em que você confia.

## No terminal
<!-- pages: terminal -->
O Pit Crew também funciona em um terminal, e a partir de outro computador por SSH: digite `pitcrew`. As conversas, o modelo e as extensões são os mesmos da janela. `pitcrew -c` continua sua última conversa, e `pitcrew "sua pergunta"` já pergunta algo. Embaixo estão as teclas que você pode usar. No próprio Pi você cola com **Ctrl+V** ou com um clique do botão direito; por SSH, com as teclas do seu próprio programa de terminal.

Quando o Pit Crew pedir permissão, pressione **1** para permitir, **2** para permitir sempre nesta conversa ou **3** para recusar. Por SSH o chaveiro pode estar bloqueado: digite então a senha dele, normalmente a mesma com que você entra. As extensões são adicionadas na janela.
