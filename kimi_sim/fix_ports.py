import re

# Fix verim_decode_stage.v ports
with open("../rtl/cpu/verim_decode_stage.v", "r") as f:
    c = f.read()

if "input  wire                  dec_valid_1," not in c:
    c = c.replace("input  wire                  if2_in_valid,", "input  wire                  if2_in_valid,\n  input  wire                  dec_valid_1,")

if "output wire [1:0]        dec_pop_count" not in c:
    c = c.replace("output reg               id_out_valid_1", "output reg               id_out_valid_1,\n  output wire [1:0]        dec_pop_count")

with open("../rtl/cpu/verim_decode_stage.v", "w") as f:
    f.write(c)
