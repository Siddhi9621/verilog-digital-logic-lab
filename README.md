# Verilog Digital Logic Lab

Verilog HDL designs with self-checking testbenches: a 4-bit ALU, a parameterized synchronous FIFO, and an 8N1 UART transmitter. Each testbench compares outputs against expected values, counts checks and errors, writes a VCD waveform file, and prints a PASS or FAIL line.

These are personal practice designs covering digital logic topics from Electronics and Communication Engineering: combinational arithmetic, sequential storage, and finite state machines.

## Modules

| Design | RTL | Testbench | What it does |
| --- | --- | --- | --- |
| 4-bit ALU | `rtl/alu_4bit.v` | `tb/tb_alu_4bit.v` | Combinational ALU with 8 operations and carry, overflow, and zero flags. |
| Synchronous FIFO | `rtl/sync_fifo.v` | `tb/tb_sync_fifo.v` | Single-clock FIFO with parameters for width and depth, full and empty flags, and protection against overflow and underflow. |
| UART transmitter | `rtl/uart_tx.v` | `tb/tb_uart_tx.v` | Finite state machine that sends 8N1 serial frames, LSB first, with a configurable baud divider. |

```
verilog-digital-logic-lab/
├── rtl/
│   ├── alu_4bit.v
│   ├── sync_fifo.v
│   └── uart_tx.v
├── tb/
│   ├── tb_alu_4bit.v
│   ├── tb_sync_fifo.v
│   └── tb_uart_tx.v
└── README.md
```

## Ports

### alu_4bit

| Port | Direction | Width | Description |
| --- | --- | --- | --- |
| `a`, `b` | input | 4 | Operands |
| `opcode` | input | 3 | 000 ADD, 001 SUB, 010 AND, 011 OR, 100 XOR, 101 NOT a, 110 shift left, 111 shift right |
| `result` | output | 4 | Operation result |
| `carry` | output | 1 | Carry-out for ADD, borrow for SUB, shifted-out bit for shifts |
| `overflow` | output | 1 | Signed two's complement overflow for ADD and SUB |
| `zero` | output | 1 | High when `result` is zero |

### sync_fifo

Parameters: `WIDTH` (default 8), `DEPTH` (default 8).

| Port | Direction | Width | Description |
| --- | --- | --- | --- |
| `clk` | input | 1 | Clock, rising edge |
| `rst` | input | 1 | Synchronous reset, active high |
| `wr_en`, `rd_en` | input | 1 | Write and read requests |
| `din` | input | WIDTH | Data to write |
| `dout` | output | WIDTH | Word returned by the last successful read |
| `full`, `empty` | output | 1 | Status flags |
| `count` | output | log2(DEPTH)+1 | Number of stored words |

A write while full is ignored, and a read while empty is ignored. If the FIFO is full and a read and a write arrive in the same cycle, both happen, so the new word is kept.

### uart_tx

Parameters: `CLK_FREQ` (default 50,000,000), `BAUD_RATE` (default 115,200).

| Port | Direction | Width | Description |
| --- | --- | --- | --- |
| `clk` | input | 1 | Clock, rising edge |
| `rst` | input | 1 | Synchronous reset, active high |
| `tx_start` | input | 1 | Pulse to send `tx_data`; ignored while busy |
| `tx_data` | input | 8 | Byte to transmit |
| `tx` | output | 1 | Serial output, idle high |
| `tx_busy` | output | 1 | High for the whole frame |

States: IDLE, START, DATA, STOP.

## Simulation

The designs were compiled and simulated with Icarus Verilog 12.

```bash
mkdir -p sim
iverilog -g2005 -Wall -o sim/alu_4bit.vvp  rtl/alu_4bit.v  tb/tb_alu_4bit.v  && vvp sim/alu_4bit.vvp
iverilog -g2005 -Wall -o sim/sync_fifo.vvp rtl/sync_fifo.v tb/tb_sync_fifo.v && vvp sim/sync_fifo.vvp
iverilog -g2005 -Wall -o sim/uart_tx.vvp   rtl/uart_tx.v   tb/tb_uart_tx.v   && vvp sim/uart_tx.vvp
```

Open a waveform with GTKWave, for example `gtkwave tb_uart_tx.vcd`.

## Simulation Results

```
PASS tb_alu_4bit: 1040 checks, 0 errors
PASS tb_sync_fifo: 23 checks, 0 errors
  sent 55, decoded 55
  sent a3, decoded a3
  sent 00, decoded 00
  sent ff, decoded ff
  sent 4b, decoded 4b
PASS tb_uart_tx: 77 checks, 0 errors
```

The ALU testbench adds an exhaustive sweep of ADD, AND, OR, and XOR over all 256 input pairs. The FIFO testbench uses a depth of 5 to exercise pointer wrap-around. The UART testbench samples each bit in the middle of its period, the way a receiver does.

## Skills Demonstrated

- Verilog RTL for combinational and sequential logic
- Finite state machine design for serial communication
- Parameterized modules and synchronous reset
- Self-checking testbenches and waveform inspection
