# ECE4203-Final_Project
A Serialiser with 8B/10B Encoding. This repository contains the Verilog source code, LTspice schematic, and other testbenches. A complete report including waveforms, calculations, and a summary can be found [here](docs/ECE4203-Report.pdf)\

**LTspice Schematic**
![LTspice Schematic](images/schematic.png)

**Source Files**\
Encoder:      [encoder.v](Verilog/src/encoder.v)\
Serializer:   [serializer.v](Verilog/src/serializer.v)\
Top Module:   [encoder_serializer.v](Verilog/src/encoder_serializer.v)

**Test Benches**\
Encoder:     [encoder_tb.v](Verilog/tb/encoder_tb.v)\
Serializer:  [serializer_tb.v](Verilog/tb/serializer_tb.v)\
Top Module:  [encoder_serializer_tb.v](Verilog/tb/encoder_serializer_tb.v)\
PWL Export:  [pwl_export_tb.v](Verilog/tb/pwl_export_tb.v)

**Test Output**\
![Output](images/test_output.png)

**LTspice Files**\
Schematic: [Final_Lab.asc](LTspice/Final_Lab.asc)\
Netlist:   [Final_Lab.net](LTspice/Final_Lab.net)

**Report**\
Lab Documentation: [FCE4203-Report.pdf](docs/ECE4203-Report.pdf)
