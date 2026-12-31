![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg) ![](../../workflows/fpga/badge.svg)

# Happy New Year!

A New Year greeting card on a 640x480 VGA screen, drawn entirely by logic: there is no frame buffer and no particle memory. Every pixel is computed from the beam position and a frame counter.

Fireworks: two fireworks go off half a cycle apart, one in each half of the screen, so a single set of geometry hardware draws both. A rocket climbs, flashes and opens into sixteen spark streaks with glowing tails and an inner ring. The sparks sag, fade and twinkle out. Position and colour change with each launch.
Greetings: "HAPPY NEW YEAR!" and the Filipino "MANIGONG BAGONG TAON!" use a 7 x 7 block font. They appear letter by letter, one line after the other, with a white shine sweeping over them. The sequence repeats every 512 frames.
Stars: a sparse, fixed star field.
Colour is 2 bits per channel. The design expects a 25.175 MHz clock.

# Video


https://github.com/user-attachments/assets/22245ff6-9f44-4399-8a89-554f6b068e9d

VGA playground:
https://vga-playground.com/?repo=https://github.com/alexandercoabad/HappyNewYear



# Layout
https://gds-viewer.tinytapeout.com/?model=https://alexandercoabad.github.io/HappyNewYear/tinytapeout.oas&pdk=sky130A

<img width="855" height="602" alt="Screenshot 2026-12-31 at 5 24 45 PM" src="https://github.com/user-attachments/assets/54124e79-6774-4ec9-99ef-0758e1aac7e3" />


# Tiny Tapeout Verilog Project Template

- [Read the documentation for project](docs/info.md)

## What is Tiny Tapeout?

Tiny Tapeout is an educational project that aims to make it easier and cheaper than ever to get your digital and analog designs manufactured on a real chip.

To learn more and get started, visit https://tinytapeout.com.

## Set up your Verilog project

1. Add your Verilog files to the `src` folder.
2. Edit the [info.yaml](info.yaml) and update information about your project, paying special attention to the `source_files` and `top_module` properties. If you are upgrading an existing Tiny Tapeout project, check out our [online info.yaml migration tool](https://tinytapeout.github.io/tt-yaml-upgrade-tool/).
3. Edit [docs/info.md](docs/info.md) and add a description of your project.
4. Adapt the testbench to your design. See [test/README.md](test/README.md) for more information.

The GitHub action will automatically build the ASIC files using [LibreLane](https://www.zerotoasiccourse.com/terminology/librelane/).

## Enable GitHub actions to build the results page

- [Enabling GitHub Pages](https://tinytapeout.com/faq/#my-github-action-is-failing-on-the-pages-part)

## Resources

- [FAQ](https://tinytapeout.com/faq/)
- [Digital design lessons](https://tinytapeout.com/digital_design/)
- [Learn how semiconductors work](https://tinytapeout.com/siliwiz/)
- [Join the community](https://tinytapeout.com/discord)
- [Build your design locally](https://www.tinytapeout.com/guides/local-hardening/)

## What next?

- [Submit your design to the next shuttle](https://app.tinytapeout.com/).
- Edit [this README](README.md) and explain your design, how it works, and how to test it.
- Share your project on your social network of choice:
  - LinkedIn [#tinytapeout](https://www.linkedin.com/search/results/content/?keywords=%23tinytapeout) [@TinyTapeout](https://www.linkedin.com/company/100708654/)
  - Mastodon [#tinytapeout](https://chaos.social/tags/tinytapeout) [@matthewvenn](https://chaos.social/@matthewvenn)
  - X (formerly Twitter) [#tinytapeout](https://twitter.com/hashtag/tinytapeout) [@tinytapeout](https://twitter.com/tinytapeout)
  - Bluesky [@tinytapeout.com](https://bsky.app/profile/tinytapeout.com)
