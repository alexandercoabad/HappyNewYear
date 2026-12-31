<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

A New Year greeting card on a 640x480 VGA screen, drawn entirely by logic: there is no frame buffer and no particle
memory. Every pixel is computed from the beam position and a frame counter.

- **Fireworks:** two fireworks go off half a cycle apart, one in each half of the screen, so a single set of geometry
  hardware draws both. A rocket climbs, flashes and opens into sixteen spark streaks with glowing tails and an inner
  ring. The sparks sag, fade and twinkle out. Position and colour change with each launch.
- **Greetings:** "HAPPY NEW YEAR!" and the Filipino "MANIGONG BAGONG TAON!" use a 7 x 7 block font. They appear letter
  by letter, one line after the other, with a white shine sweeping over them. The sequence repeats every 512 frames.
- **Stars:** a sparse, fixed star field.

Colour is 2 bits per channel. The design expects a 25.175 MHz clock.

## How to test

Connect a TinyVGA Pmod to the output port and a VGA monitor to the Pmod. Set the clock to 25.175 MHz and reset the
design. The fireworks and greetings start on their own; no inputs are used.

To run the simulation, go to the `test` folder and run `make -B`. It captures three frames into `test/output` and
compares them with the images in `test/reference`.

## External hardware

- [TinyVGA Pmod](https://github.com/mole99/tiny-vga)
- VGA monitor
