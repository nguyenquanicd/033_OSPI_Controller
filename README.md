# OSPI Controller

## IP overview and status

Serial flash controller and SPI target, derived from `017_QSPI_Controller`. One parameter selects the build:

| `PARA_SPI_MODE` | Build | IO pads | Controller formats |
|---|---|---|---|
| 0 | SPI | 2 | 1-1-1 |
| 1 | QSPI | 4 | Adds 1-1-2, 1-2-2, 1-1-4, 1-4-4, 4-4-4 |
| 2 (default) | OSPI | 8 | Adds 1-1-8, 1-8-8, 8-8-8 and 8D-8D-8D with data strobe |

A second parameter selects the safety mechanisms:

| `PARA_ASIL_TARGET` | Build |
|---|---|
| 0 (default) | No added mechanism; cycle for cycle the behaviour of version 1.0 |
| 1 | Set for an ASIL B target |
| 2 | Set for an ASIL D target; each APB transfer takes one more wait state |

**Status:** version 1.1. Simulated and synthesized as an estimate; not signed off and not certified. See "Verification status".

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
├── safety/               Safety analysis for ASIL B and ASIL D
├── bug_report/           Bugs found by verification
├── research/             Empty
├── verification/
│   ├── docs/             Plan and report
│   ├── tests/            Testcases and run scripts
│   ├── models/           Flash model, reference model and host tasks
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
| [safety/ospi_asil_b_safety_spec.md](safety/ospi_asil_b_safety_spec.md), [safety/ospi_asil_d_safety_spec.md](safety/ospi_asil_d_safety_spec.md) | Safety analysis of each target, with FMEDA workbook and diagrams |
| [safety/ospi_asil_b_safety_manual.md](safety/ospi_asil_b_safety_manual.md), [safety/ospi_asil_d_safety_manual.md](safety/ospi_asil_d_safety_manual.md) | Safety manual for the SoC integrator |
| [safety/FAULT_INJECTION_REPORT_2026-12-29.md](safety/FAULT_INJECTION_REPORT_2026-12-29.md) | Fault injection on the netlist of values 1 and 2, RTL of specification 1.6 |
| [safety/RTL_CHANGE_REC17_REC20_2026-12-29.md](safety/RTL_CHANGE_REC17_REC20_2026-12-29.md) | RTL change of specification 1.7 and repeated fault injection of value 2 |
| [safety/RTL_CHANGE_REC22_REC23_2026-12-31.md](safety/RTL_CHANGE_REC22_REC23_2026-12-31.md) | RTL change of specification 1.8, fault injection and FMEDA result of value 2 |
| [sdc/m_ospi.sdc](sdc/m_ospi.sdc) | Constraints; set the period variables and `OSPI_SPI_MODE` first |
| [syn/SYN_REPORT_2026-12-27.md](syn/SYN_REPORT_2026-12-27.md) | Timing and area estimate |
| [syn/SYN_REPORT_2026-12-31.md](syn/SYN_REPORT_2026-12-31.md) | The same for value 2 of specification 1.8 |
| [verification/docs/dv_spec.md](verification/docs/dv_spec.md) | Design verification specification |
| [verification/docs/VERIFICATION_REPORT_2026-12-29.md](verification/docs/VERIFICATION_REPORT_2026-12-29.md) | Test results |
| [verification/docs/COVERAGE_REPORT_2026-12-31.md](verification/docs/COVERAGE_REPORT_2026-12-31.md) | Code coverage |
| [spec/VLSIT_OSPI_CONTROLLER_BUG_REPORT.md](spec/VLSIT_OSPI_CONTROLLER_BUG_REPORT.md) | Bug list |

The RTL also needs the sibling folders `000_Common` and `001_AsyncGrayFIFO`. Compile from `rtl/` with `filelist.f`. Define `VLSIT_SYNTHESIS` for synthesis.

## Changes against the QSPI IP

- The register offsets and fields of the QSPI IP are kept. New are `ospi_opext` (0x3C), `ospi_cap` (0x40) and the fields `octal` and `ddr` in `ospi_cmd` and `ospi_xip_cfg`. `ospi_id` reads 0x4F530101.
- Safety registers at 0x44 to 0x5C exist only with `PARA_ASIL_TARGET` 1 or 2. Software reads `ospi_safe_cap` (0x44) to detect the build.
- The IO ports are 2, 4 or 8 bits wide; the input `i_spi_dqs` is new.

## What the SoC must provide

- A strobe that is centred in the data eye and rests LOW: a delay in the SoC and a pull-down at the pad.
- Reset of all domains together, and scan inputs tied to 0 when scan is not used.

**With `PARA_ASIL_TARGET` 1 or 2:** the clock monitor, the reset monitor and the start-up LBIST are **not in this IP**. The safety scores count them, so the SoC shall build them:

- Clock monitor on `i_clk_apb`, `i_clk_axi` and `i_clk_serial`, with an independent reference clock.
- Reset monitor on the three resets and on `o_rst_n_apb_mon`, `o_rst_n_axi_mon` and `o_rst_n_serial_mon`.
- LBIST at each power-up, then the self-test of specification section 11.2.
- Fault manager that reads both alarm rails, treats equal rails as an alarm, and resets the IP after fail-stop.
- With value 2, bus managers that make and check the codes of section 6.8.

All duties are in specification section 18.3.

## Limits

- 8D-8D-8D SCLK is at most a quarter of `i_clk_serial`: 150 MHz at 600 MHz.
- No strobe preamble, no data mask (PSRAM, HyperRAM), no byte swap for devices that change the byte order in DDR mode.
- SDR reads have no sample delay, so the round trip limits SCLK.
- The target role stays one lane. XIP has one outstanding burst, no prefetch and no DMA.

## Verification status

| Item | Result |
|---|---|
| Specification tests, nine builds | PASS: 1458 runs, 0 failed, no empty coverage bin, no false alarm. |
| Tests of the inherited fixes | PASS: 432 of 432 |
| Value 0 against version 1.0 | Equal outputs in 34 830 932 compared cycles |
| Lint (Verilator) | 0 errors |
| VLSIT rule check | 0 errors; the top module holds only connections and instances |
| Formal equivalence of the hierarchy change of 2026-12-27 | Proven in 27 of 27 builds ([lint/LINT_REPORT_2026-12-27.md](lint/LINT_REPORT_2026-12-27.md)) |
| Synthesis estimate, FreePDK45 | 600 MHz and the limit of 17 cells per path are met in 27 of 27 builds; worst path 1418 ps |
| Area, mode 2, default | 94 984 / 164 153 / 217 078 µm² for value 0 / 1 / 2 |
| Safety analysis, FMEDA estimate | Value 1 meets the ASIL B limits. Value 2 reaches 99.43 % for permanent and 99.71 % for transient faults, ASIL D limit 99 %, **only with the clock monitor, reset monitor and LBIST of the SoC**. With a careful count over the last two fault campaigns the values are 99.28 % and 99.54 %; without the SoC part this count gives 98.92 % and does not pass. [Fault injection](safety/RTL_CHANGE_REC22_REC23_2026-12-31.md) was repeated on this RTL. |
| Code coverage, mode 2 with value 2 | Line 98.8 %, expression 92.7 %, toggle 83.0 % |
| Gate-level simulation with delays, formal property proofs, sign-off tools | Not run |

The ASIL D result is an estimate by FMEDA and fault injection on a netlist, not a certification. The failure rates are assumptions with a source (IEC TR 62380 and published 45 nm measurements), not foundry data. Nguyen Quan approved the test results of specification 1.5 and confirmed BUG-051 to BUG-058 on 2026-12-29; all eight bugs are closed. Nguyen Quan approved the runs of value 2 for specifications 1.6 and 1.7 on 2026-12-31. Specification 1.8 changes value 2 only: its run passed all 546 specification tests; Nguyen Quan approved it on 2027-01-01. Values 0 and 1 are proven equivalent to 1.7.

---

# Bộ điều khiển OSPI (Tiếng Việt)

## Tổng quan và trạng thái

IP điều khiển flash nối tiếp và SPI target, phát triển từ `017_QSPI_Controller`. Một tham số chọn cấu hình:

| `PARA_SPI_MODE` | Cấu hình | Số chân IO | Format của controller |
|---|---|---|---|
| 0 | SPI | 2 | 1-1-1 |
| 1 | QSPI | 4 | Thêm 1-1-2, 1-2-2, 1-1-4, 1-4-4, 4-4-4 |
| 2 (mặc định) | OSPI | 8 | Thêm 1-1-8, 1-8-8, 8-8-8 và 8D-8D-8D có data strobe |

Tham số thứ hai chọn các cơ chế safety:

| `PARA_ASIL_TARGET` | Cấu hình |
|---|---|
| 0 (mặc định) | Không thêm cơ chế; chạy giống bản 1.0 từng chu kỳ |
| 1 | Bộ cơ chế cho mục tiêu ASIL B |
| 2 | Bộ cơ chế cho mục tiêu ASIL D; mỗi lần truy cập APB thêm một chu kỳ chờ |

**Trạng thái:** phiên bản 1.1. Đã mô phỏng và ước lượng tổng hợp; chưa sign-off và chưa được chứng nhận.

Cấu trúc thư mục và danh sách file: xem phần tiếng Anh ở trên.

## Khác biệt so với IP QSPI

- Giữ nguyên địa chỉ và trường thanh ghi của IP QSPI. Phần mới: `ospi_opext` (0x3C), `ospi_cap` (0x40), các trường `octal` và `ddr` trong `ospi_cmd` và `ospi_xip_cfg`. `ospi_id` đọc ra 0x4F530101.
- Các thanh ghi safety từ 0x44 đến 0x5C chỉ có khi `PARA_ASIL_TARGET` là 1 hoặc 2. Phần mềm đọc `ospi_safe_cap` (0x44) để nhận biết cấu hình.
- Cổng IO rộng 2, 4 hoặc 8 bit; thêm chân vào `i_spi_dqs`.

## SoC phải cung cấp

- Strobe nằm giữa vùng dữ liệu ổn định và nghỉ ở mức thấp: mạch trễ trong SoC và điện trở kéo xuống ở pad.
- Reset đồng thời mọi miền clock; nối các chân scan về 0 nếu không dùng.

**Khi `PARA_ASIL_TARGET` là 1 hoặc 2:** bộ giám sát clock, bộ giám sát reset và LBIST khi khởi động **không nằm trong IP này**. Điểm safety có tính các phần đó, nên SoC phải tự làm:

- Giám sát `i_clk_apb`, `i_clk_axi` và `i_clk_serial` bằng một clock tham chiếu độc lập.
- Giám sát ba reset vào và ba ngõ ra `o_rst_n_apb_mon`, `o_rst_n_axi_mon`, `o_rst_n_serial_mon`.
- Chạy LBIST mỗi lần bật nguồn, sau đó chạy tự kiểm tra theo mục 11.2 của đặc tả.
- Bộ quản lý lỗi đọc cả hai dây cảnh báo, xem hai dây bằng nhau là có cảnh báo, và reset IP sau khi IP tự dừng.
- Với giá trị 2, bus manager phải tạo và kiểm tra mã theo mục 6.8.

Danh sách đầy đủ nằm ở mục 18.3 của đặc tả.

## Giới hạn

- SCLK của 8D-8D-8D tối đa bằng một phần tư `i_clk_serial`: 150 MHz ở 600 MHz.
- Chưa hỗ trợ strobe có preamble, data mask (PSRAM, HyperRAM) và đảo byte cho flash đổi thứ tự byte ở chế độ DDR.
- Đọc SDR không có mạch trễ lấy mẫu, nên độ trễ khứ hồi giới hạn SCLK.
- Vai trò target vẫn chỉ dùng một lane. XIP xử lý một burst mỗi lần, không có prefetch và DMA.

## Trạng thái kiểm tra

| Mục | Kết quả |
|---|---|
| Test theo đặc tả, chín cấu hình | ĐẠT: 1458 lượt, 0 lỗi, đủ coverage, không có cảnh báo giả. |
| Test cho các lỗi đã sửa | ĐẠT: 432/432 |
| Giá trị 0 so với bản 1.0 | Ngõ ra giống nhau trong 34 830 932 chu kỳ đã so sánh |
| Lint (Verilator) | 0 lỗi |
| Kiểm tra quy tắc VLSIT | 0 lỗi; module top chỉ còn kết nối và instance |
| Chứng minh tương đương cho lần đổi cấu trúc 2026-12-27 | Đạt ở 27/27 cấu hình ([lint/LINT_REPORT_2026-12-27.md](lint/LINT_REPORT_2026-12-27.md)) |
| Ước lượng tổng hợp, FreePDK45 | Đạt 600 MHz và giới hạn 17 cổng trên một đường ở 27/27 cấu hình; đường chậm nhất 1418 ps |
| Diện tích, mode 2, cấu hình mặc định | 94 984 / 164 153 / 217 078 µm² cho giá trị 0 / 1 / 2 |
| Phân tích safety, ước tính bằng FMEDA | Giá trị 1 đạt ngưỡng ASIL B. Giá trị 2 đạt 99,43 % cho lỗi vĩnh viễn và 99,71 % cho lỗi thoáng qua, ngưỡng ASIL D là 99 %, **chỉ khi SoC có bộ giám sát clock, giám sát reset và LBIST**. Tính thận trọng trên hai đợt tiêm lỗi gần nhất thì được 99,28 % và 99,54 %; nếu thiếu phần của SoC, cách tính này cho 98,92 % và không qua ngưỡng. [Tiêm lỗi](safety/RTL_CHANGE_REC22_REC23_2026-12-31.md) đã chạy lại trên RTL này. |
| Code coverage, mode 2 với giá trị 2 | Dòng lệnh 98,8 %, biểu thức 92,7 %, toggle 83,0 % |
| Mô phỏng mức cổng có trễ, chứng minh thuộc tính formal, công cụ sign-off | Chưa chạy |

Kết quả ASIL D là ước tính bằng FMEDA và tiêm lỗi trên netlist, không phải chứng nhận. Tỉ lệ lỗi là giả định có nguồn (IEC TR 62380 và số đo 45 nm đã công bố), không phải dữ liệu của nhà máy. Nguyen Quan đã duyệt kết quả test của đặc tả 1.5 và xác nhận BUG-051 đến BUG-058 ngày 2026-12-29; cả tám lỗi đã đóng. Nguyen Quan đã duyệt hai lượt chạy giá trị 2 cho đặc tả 1.6 và 1.7 ngày 2026-12-31. Đặc tả 1.8 chỉ thay đổi giá trị 2: lượt chạy đạt cả 546 test đặc tả; Nguyen Quan đã duyệt ngày 2027-01-01. Giá trị 0 và 1 đã được chứng minh tương đương bản 1.7.
