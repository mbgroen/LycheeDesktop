# Ajuda do Pit Crew

## Perguntar algo
<!-- pages: chat -->
Escreva a pergunta em baixo e prima Enter; Shift+Enter começa uma nova linha. A resposta aparece enquanto é escrita, e **Parar** interrompe-a. À esquerda estão as suas conversas. **Nova conversa** (Ctrl+N) começa uma vazia; o caixote apaga uma, mas os ficheiros da sua pasta ficam.

## Adicionar ficheiros e imagens
<!-- pages: chat -->
Clique no clipe, arraste ficheiros para a conversa ou cole uma imagem copiada. Vê-os por cima da sua pergunta e retira-os com a cruz. O Pit Crew só recebe uma cópia desses ficheiros, não a pasta onde estão, e não os pode alterar. O que adiciona vai para o fornecedor do modelo. Se eliminar a conversa, as cópias também desaparecem.

## Permitir algo
<!-- pages: chat -->
O Pit Crew pode criar e alterar ficheiros na sua pasta e executar lá comandos. Primeiro pergunta e mostra exatamente o que quer fazer.

- **Permitir**: só desta vez.
- **Permitir isto sempre nesta conversa**: aqui não volta a perguntar, até clicar em **Voltar a perguntar**.
- **Recusar**: não acontece.

Em caso de dúvida, recuse e pergunte ao Pit Crew para que serve.

## Opções de uma conversa
<!-- pages: options -->
Com **Opções** escolhe o que vale para esta conversa. Uma conversa nova começa outra vez com as escolhas normais.

- **Modelo**: o modelo desta conversa. Nem todos os modelos conseguem ver imagens.
- **Internet**: **Desligada**: nada na conversa a pode usar. **Só extensões**: o normal; o Pit Crew não tem internet. **Ligada**: os comandos também a podem usar, e poderiam enviar o que o Pit Crew pode ler. Veja bem o que ele pede.
- **Reflexão**: mais longa ajuda nas perguntas difíceis, mas demora mais e pode custar mais.
- **Extensões**: quais participam.

Depois de uma alteração, o Pit Crew volta a pedir autorização para o que era sempre permitido.

## Obter uma chave
<!-- pages: setup -->
Escolha um fornecedor e clique em **Criar uma chave…**. No site cria uma conta e uma chave. Copie a chave, cole-a no Pit Crew e clique em **Verificar e guardar**. Nunca dê uma chave a outra pessoa.

- **OpenRouter** é grátis: basta uma conta. Tem cerca de 50 perguntas por dia, e uma tarefa pode gastar várias. O fornecedor pode alterar esse número.
- **Anthropic** e **OpenAI** cobram o que usar. Uma assinatura da aplicação deles não conta para isto.

Um modelo gratuito está às vezes ocupado ou lento; escolha então outro. Alguns só funcionam se permitir, nas definições de privacidade do site da OpenRouter, que as suas perguntas sejam usadas para os melhorar.

## O que pode ver
<!-- pages: setup -->
O Pit Crew só vê os ficheiros da pasta que escolher e os que adicionar a uma pergunta, não os seus outros ficheiros. Não tem internet, a não ser que a ligue para uma conversa. O que lê é enviado para o fornecedor. Por isso, mantenha palavras-passe e assuntos privados de outros fora dessa pasta, e guarde uma cópia dos ficheiros que não pode perder.

## Adicionar uma extensão
<!-- pages: extensions -->
Uma extensão permite ao Pit Crew fazer algo novo. Clique em **Adicionar uma extensão** e cole o que o site dela indica para outros assistentes: um comando, um endereço web ou um pedaço de definições. Escreva a chave se for precisa, escolha o que pode fazer e clique em **Verificar e adicionar**. O Pit Crew inicia-a uma vez e mostra o que ela sabe fazer. Se isso falhar, nada é guardado.

O interruptor liga-a e desliga-a. Clique numa extensão para a alterar ou remover. Algumas precisam primeiro de um programa: para um comando que começa por `npx`, instale o pacote `npm`.

## Adicionar um ficheiro de extensão
<!-- pages: extensions -->
Algumas extensões são um ficheiro que termina em `.mcpb`. Faça duplo clique nele em Ficheiros, ou clique em **Adicionar uma extensão** e depois em **Escolher um ficheiro…**. Vê quem diz tê-la criado e o que pode fazer; ninguém o verificou. Preencha as definições e clique em **Verificar e adicionar**. Um ficheiro mais recente da mesma extensão substitui o antigo e mantém as suas definições.

Depois é uma extensão própria na lista. Clique em **Definições** ao lado dela para alterar as definições mais tarde ou para a remover. Já não precisa do ficheiro.

Se precisar do Node, o Pit Crew instala-o com um clique. Alguns ficheiros são só para Mac ou Windows; nesse caso o Pit Crew avisa. Se uma definição pedir um ficheiro oculto, como uma chave para SSH, escreva onde está, por exemplo `~/.ssh/id_ed25519`: a extensão só pode ler esse ficheiro.

## O que uma extensão pode fazer
<!-- pages: extensions -->
Uma extensão é um programa de outra pessoa, por isso está isolada. Só vê as pastas que escolher e só usa a rede se o permitir. As chaves dela estão no porta-chaves. O Pit Crew pergunta antes de usar uma extensão; **Permitir isto sempre nesta conversa** vale então para uma só coisa que a extensão sabe fazer, não para todas.

Uma extensão com um endereço web funciona no computador de outra pessoa, e o que o Pit Crew pede vai para lá. Por isso, adicione apenas uma extensão em que confia.

## No terminal
<!-- pages: terminal -->
O Pit Crew também funciona num terminal, e a partir de outro computador por SSH: escreva `pitcrew`. As conversas, o modelo e as extensões são os mesmos da janela. `pitcrew -c` continua a sua última conversa, e `pitcrew "a sua pergunta"` pergunta logo algo. Em baixo estão as teclas que pode usar. No próprio Pi cola-se com **Ctrl+V** ou com um clique no botão direito; por SSH, com as teclas do seu próprio programa de terminal. Com **F6** escolhe as opções da conversa, e com **Ctrl+O** adiciona um ficheiro.

Quando o Pit Crew pedir permissão, prima **1** para permitir, **2** para permitir sempre nesta conversa ou **3** para recusar. Por SSH o porta-chaves pode estar bloqueado: escreva então a palavra-passe dele, normalmente a que usa para iniciar sessão. As extensões são adicionadas na janela.
