# Ajuda do Pi Lab

## Os pinos
<!-- pages: pins -->
O Pi tem 40 pinos para ligar LED, botões e sensores. O Pi Lab mostra-os todos. Clique num pino para ver o que faz.

![Pi Lab com o mapa de pinos](images/pins.png)

Para um pino GPIO escolhe:

- **Entrada**: medir algo, como um botão.
- **Saída**: ligar e desligar algo, como um LED.
- **PWM**: regular um LED ou a velocidade de um motor.

Com Entrada ou Saída vê um exemplo em Python que pode **copiar** ou abrir no editor de código. **Desfazer** repõe cada pino que o Pi Lab alterou.

Com o teclado, **Tab** leva aos pinos e as **setas** escolhem um.

## Em segurança
Os pinos trabalham a **3,3 volts**. Nunca conecte 5 volts a um pino GPIO e ponha sempre uma resistência antes de um LED. Se tiver dúvidas, desligue o Pi antes de mexer nos fios.

## Interfaces
<!-- pages: interfaces -->
Ligue ou desligue **I²C**, **SPI**, **serial** e **1-Wire**: formas de o Pi falar com sensores e outras peças. Às vezes é preciso reiniciar para funcionar. À direita vê o que está ligado: sensores, uma câmera, um HAT (placa de expansão) ou um dispositivo PCIe.

## Primeiros projetos
<!-- pages: projects -->
Pequenos projetos para começar, desde um LED intermitente até um sensor de temperatura. Cada um diz o que precisa e como ligar. **Mostrar no mapa de pinos** marca os pinos a usar, e pode abrir o código diretamente no editor.

![Os primeiros projetos](images/projects.png)
