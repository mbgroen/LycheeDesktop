# Pi Lab help

## The pins
<!-- pages: pins -->
The Pi has 40 pins to connect LEDs, buttons and sensors to. Pi Lab shows them all. Click a pin to see what it does.

![Pi Lab with the pin map](images/pins.png)

For a GPIO pin you choose:

- **Input**: measure something, like a button.
- **Output**: switch something on and off, like an LED.
- **PWM**: dim an LED or set the speed of a motor.

With Input or Output you see an example in Python, which you can **copy** or open in your code editor. **Undo** puts back every pin Pi Lab changed.

With the keyboard, **Tab** goes to the pins and the **arrow keys** choose one.

## Stay safe
The pins work at **3.3 volts**. Never connect 5 volts to a GPIO pin, and always put a resistor in front of an LED. Switch the Pi off before you move wires if you are not sure.

## Interfaces
<!-- pages: interfaces -->
Turn **I²C**, **SPI**, **serial** and **1-Wire** on or off: ways for the Pi to talk to sensors and other parts. Sometimes you need to restart for the change to work. On the right you see what is connected: sensors, a camera, a HAT (add-on board) or a PCIe device.

## Starter projects
<!-- pages: projects -->
Small projects to begin with, from a blinking LED to a temperature sensor. Each one says what you need and how to connect it. **Show on the pin map** marks the pins to use, and you can open the code straight in your editor.

![The starter projects](images/projects.png)
