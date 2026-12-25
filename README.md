# OSPI Controller

## IP overview and status

Serial flash controller and SPI target, derived from `017_QSPI_Controller`. One parameter selects the build:

| `PARA_SPI_MODE` | Build | IO pads | Controller formats |
|---|---|---|---|
| 0 | SPI | 2 | 1-1-1 |
| 1 | QSPI | 4 | Adds 1-1-2, 1-2-2, 1-1-4, 1-4-4, 4-4-4 |
| 2 (default) | OSPI | 8 | Adds 1-1-8, 1-8-8, 8-8-8 and 8D-8D-8D with data strobe |

**Status:** first version. Simulated and synthesized as an estimate; not signed off. See "Verification status".

## Standard directory structure

~~~text
033_OSPI_Controller/
├── README.md             IP description and status
├── LICENSE               Usage terms
├── Makefile              lint, rule, verify, bugs, syn
├── spec/                 Design specification, CSR workbook, figures/
├── rtl/                  Synthesizable RTL; the sole filelist is filelist.f
├── lint/                 Lint and rule-check report
├── cdc/                  Clock-domain-crossing analysis
├── rdc/                  Reset-domain-crossing analysis
├── sdc/                  Timing constraints
├── syn/                  Synthesis scripts and report
├── research/             Empty
├── verification/
│   ├── docs/             Plan and report
│   ├── tests/            Testcases and run scripts
│   ├── models/           Flash model
│   ├── env/              Bench tasks, BFM and checkers
│   └── sim/              Run outputs
├── review/reference/     Empty
└── archive/              Empty
~~~

## Package contents

| Path | Purpose |
|---|---|
| [spec/VLSIT_OSPI_CONTROLLER_HDS.md](spec/VLSIT_OSPI_CONTROLLER_HDS.md) | Design specification; section 6.7 covers the octal formats |
| [spec/ospi_CSR_Specification_RTL.xlsx](spec/ospi_CSR_Specification_RTL.xlsx) | Register workbook, the source of `rtl/csr/` |
| [rtl/m_ospi.sv](rtl/m_ospi.sv) | Top module |
| [rtl/m_ospi_ctrl_core.sv](rtl/m_ospi_ctrl_core.sv) | Selects the SDR or the 8D engine |
| [rtl/m_ospi_ddr_engine.sv](rtl/m_ospi_ddr_engine.sv), [rtl/m_ospi_dqs_capture.sv](rtl/m_ospi_dqs_capture.sv) | 8D-8D-8D engine and strobe capture |
| [sdc/m_ospi.sdc](sdc/m_ospi.sdc) | Constraints; set the period variables and `OSPI_SPI_MODE` first |
| [syn/SYN_REPORT_2026-12-24.md](syn/SYN_REPORT_2026-12-24.md) | Timing and area estimate |
| [verification/docs/VERIFICATION_REPORT_2026-12-24.md](verification/docs/VERIFICATION_REPORT_2026-12-24.md) | Test results |

The RTL also needs the sibling folders `000_Common` and `001_AsyncGrayFIFO`. Compile from `rtl/` with `filelist.f`. Define `VLSIT_SYNTHESIS` for synthesis.

## Changes against the QSPI IP

- The register offsets and fields of the QSPI IP are kept. New are `ospi_opext` (0x3C), `ospi_cap` (0x40) and the fields `octal` and `ddr` in `ospi_cmd` and `ospi_xip_cfg`. `ospi_id` reads 0x4F530100.
- The IO ports are 2, 4 or 8 bits wide; the input `i_spi_dqs` is new.

## What the SoC must provide

- A strobe that is centred in the data eye and rests LOW: a delay in the SoC and a pull-down at the pad.
- Reset of all domains together, and scan inputs tied to 0 when scan is not used.

## Limits

- 8D-8D-8D SCLK is at most a quarter of `i_clk_serial`: 150 MHz at 600 MHz.
- No strobe preamble, no data mask (PSRAM, HyperRAM), no byte swap for devices that change the byte order in DDR mode.
- SDR reads have no sample delay, so the round trip limits SCLK.
- The target role stays one lane. XIP has one outstanding burst, no prefetch and no DMA.

## Verification status

The specification tests passed in all builds with 0 failed runs, 0 checker violations and no empty coverage bin: 136 runs for `PARA_SPI_MODE = 2`, 122 runs for `PARA_SPI_MODE = 1`, 117 runs for `PARA_SPI_MODE = 0`. The 48 tests of the inherited fixes and of two fixes made on this IP, including `TC_TIMING_600`, passed in each build. The estimate meets 600 MHz on FreePDK45, pre-layout.

Not done: commercial simulator, CDC and RDC tools, sign-off STA, gate-level simulation, formal proofs, and a vendor flash model or real flash. The VLSIT rule check has 0 errors and 48 warnings ([lint/LINT_REPORT_2026-12-24.md](lint/LINT_REPORT_2026-12-24.md)).

---

# Bộ điều khiển OSPI (Tiếng Việt)

## Tổng quan và trạng thái

IP điều khiển flash nối tiếp và SPI target, phát triển từ `017_QSPI_Controller`. Một tham số chọn cấu hình:

| `PARA_SPI_MODE` | Cấu hình | Số chân IO | Format của controller |
|---|---|---|---|
| 0 | SPI | 2 | 1-1-1 |
| 1 | QSPI | 4 | Thêm 1-1-2, 1-2-2, 1-1-4, 1-4-4, 4-4-4 |
| 2 (mặc định) | OSPI | 8 | Thêm 1-1-8, 1-8-8, 8-8-8 và 8D-8D-8D có data strobe |

**Trạng thái:** phiên bản đầu. Đã mô phỏng và ước lượng tổng hợp; chưa sign-off.

Cấu trúc thư mục và danh sách file: xem phần tiếng Anh ở trên.

## Khác biệt so với IP QSPI

- Giữ nguyên địa chỉ và trường thanh ghi của IP QSPI. Phần mới: `ospi_opext` (0x3C), `ospi_cap` (0x40), các trường `octal` và `ddr` trong `ospi_cmd` và `ospi_xip_cfg`. `ospi_id` đọc ra 0x4F530100.
- Cổng IO rộng 2, 4 hoặc 8 bit; thêm chân vào `i_spi_dqs`.

## SoC phải cung cấp

- Strobe nằm giữa vùng dữ liệu ổn định và nghỉ ở mức thấp: mạch trễ trong SoC và điện trở kéo xuống ở pad.
- Reset đồng thời mọi miền clock; nối các chân scan về 0 nếu không dùng.

## Giới hạn

- SCLK của 8D-8D-8D tối đa bằng một phần tư `i_clk_serial`: 150 MHz ở 600 MHz.
- Chưa hỗ trợ strobe có preamble, data mask (PSRAM, HyperRAM) và đảo byte cho flash đổi thứ tự byte ở chế độ DDR.
- Đọc SDR không có mạch trễ lấy mẫu, nên độ trễ khứ hồi giới hạn SCLK.
- Vai trò target vẫn chỉ dùng một lane. XIP xử lý một burst mỗi lần, không có prefetch và DMA.

## Trạng thái kiểm tra

Test theo đặc tả đạt ở cả ba cấu hình, không có lần chạy lỗi, không có vi phạm checker và không còn bin coverage trống: 136 lần chạy với `PARA_SPI_MODE = 2`, 122 lần chạy với `PARA_SPI_MODE = 1`, 117 lần chạy với `PARA_SPI_MODE = 0`. 48 test của các lỗi đã sửa trước đây, gồm `TC_TIMING_600`, đạt ở từng cấu hình. Ước lượng trên FreePDK45 trước layout đạt 600 MHz.

Chưa làm: chạy simulator thương mại, công cụ CDC và RDC, STA sign-off, mô phỏng gate-level, formal, và kiểm tra với mô hình flash của hãng hoặc flash thật. Rule check VLSIT: 0 lỗi, 48 cảnh báo ([lint/LINT_REPORT_2026-12-24.md](lint/LINT_REPORT_2026-12-24.md)).
