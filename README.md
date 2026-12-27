# WB-UART

A simple, synthesizable UART IP core in VHDL-93 with a Wishbone B4 pipelined slave interface.

<p align="center">
  <img src="docs/wb-uart.svg" alt="wb_uart ports: inputs on the left, outputs on the right" width="420">
</p>

## Features

- Wishbone B4 pipelined slave, one request per cycle
- TX and RX FIFOs with configurable depth
- Configurable word size, up to 32 bits
- 16-bit baud rate divider
- Status register with FIFO and busy flags
- RX input synchronizer, mid-bit sampling and discard of frames with stop-bit errors
- Synchronous reset and no vendor-specific primitives or attributes, portable to FPGA and ASIC

## Parameters

| Generic      | Default | Description |
|:-------------|:-------:|:------------|
| `FIFO_DEPTH` | 8       | Depth of the TX and RX FIFOs |
| `DATA_WIDTH` | 8       | Word size in bits (up to 32) |

## Bus Interface

Each request is acknowledged on the next cycle, and `stall_o` is never asserted.

> [!IMPORTANT]
> Classic-cycle masters that hold `stb_i` until `ack_o` are **not** supported: each access would be executed twice.

## Registers

| Address | Name | Access | Description |
|:-------:|:----:|:------:|:------------|
| `00`    | STAT | R      | Status flags |
| `01`    | CTRL | R      | Reserved. Reads as `0x3`; writes are ignored |
| `10`    | BRDV | R/W    | Baud rate divider (16-bit) |
| `11`    | TXRX | R/W    | Write: data to transmit. Read: received data |

### STAT

| Bit | Name     | Description |
|:---:|:---------|:------------|
| 5   | TX_READY | TX FIFO is not full |
| 4   | RX_READY | RX FIFO is not full |
| 3   | TX_VALID | TX FIFO has data |
| 2   | RX_VALID | RX FIFO has data to read |
| 1   | TX_BUSY  | Transmitter is active |
| 0   | RX_BUSY  | Receiver is active |

The busy flags follow the activity on the serial line, not the FIFOs. A byte moving between a FIFO and the line can leave both `VALID` and `BUSY` low for one cycle: before the start bit in TX, and after the stop bit in RX. Use `TX_READY` to decide when to write new data, and `RX_VALID` to decide when to read.

### BRDV

The bit period is BRDV clock cycles: `BRDV = clock frequency / baud rate`.

- `0` (reset value) turns the transmitter and receiver off. A frame in progress completes first, and TX data stays queued in the FIFO.
- The transmitter works with any non-zero value. The receiver needs at least 2, and 16 or more is recommended to tolerate line phase and baud mismatch.
- A new value is applied at the start of the next frame.
- Byte writes update only the lanes selected by `sel_i`.

### TXRX

The data is `DATA_WIDTH` bits wide. A write is queued only when `sel_i` selects every byte lane covered by `DATA_WIDTH`.

## Usage

Requires [GHDL](https://github.com/ghdl/ghdl) and `make`.

```bash
make simulation                # run the testbench with 8-bit data
make simulation DATA_WIDTH=7   # run it with another word size
make synthesis                 # generate Verilog in syn/wb_uart.v
make clean                     # remove build artifacts
```

## Project Structure

```text
rtl/
  wb_uart.vhd     Top level
  uart_csrs.vhd   Wishbone interface and registers
  uart.vhd        Datapath
  uart_tx.vhd     Transmitter
  uart_rx.vhd     Receiver
  uart_fifo.vhd   FIFO
  uart_sync.vhd   RX input synchronizer
  uart_pkg.vhd    Constants and utilities
tbs/              Testbench
docs/             Documentation images
```

## License

[MIT](LICENSE)
