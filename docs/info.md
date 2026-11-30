<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

This project simulates a hybrid solar energy system using VGA graphics. It shows a solar panel, battery, inverter, electrical grid, and house connected by animated lines that represent the flow of electricity.

The system uses solar energy first, then the battery if solar power is unavailable, and finally the electrical grid. The animations change depending on the active energy source.

It can also simulate battery charging and sending extra solar energy back to the electrical grid.

## How to test

The project can be tested using the **Tiny Tapeout VGA Playground** and a **Gamepad Pmod** controller.

The buttons control the following functions:

- **A:** Turn solar energy ON/OFF.
- **B:** Turn the electrical grid ON/OFF.
- **X:** Enable/disable battery availability.
- **Y:** Turn the house electricity ON/OFF.
- **L:** Enable/disable battery backup.
- **R:** Set the battery as full or not full.
- **SELECT:** Enable/disable extra solar energy.
- **START:** Reset the simulation.

By pressing these buttons, the user can see how the electricity flows between the components and how the system changes its energy source.

## External hardware

This project requires:

- **VGA Display:** To visualize the hybrid solar energy system.
- **Gamepad Pmod:** To control the different energy sources and system functions.
- **Tiny VGA Pmod:** To connect the VGA display to the Tiny Tapeout board.

No real solar panels, batteries, or electrical connections are needed because the system is simulated using VGA graphics.
