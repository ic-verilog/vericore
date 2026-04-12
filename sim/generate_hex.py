# Assembler for Directed Tests
# Translates RISC-V instructions into hex format for the TB memory model.

def assemble_to_hex(instructions):
    hex_code = ""
    for i in range(0, len(instructions), 2):
        if i + 1 < len(instructions):
            # Combine two 32-bit instructions into a 64-bit hex value
            hex_code += f"{instructions[i+1]}{instructions[i]}\n"
        else:
            # Padding if only one instruction remains
            hex_code += f"00000000{instructions[i]}\n"
    return hex_code

# lb_test.s assembly (hand-assembled for simplicity)
lb_test_code = [
    "900002b7", # lui t0, 0x90000
    "00007337", # lui t1, 0x7
    "f8030313", # addi t1, t1, 0xf80
    "0062b023", # sd t1, 0(t0)
    "00028383", # lb t2, 0(t0)
    "f8000e13", # li t3, 0xffffff80
    "00e39463", # bne t2, t3, 8 (fail)
    "00128483", # lb t4, 1(t0)
    "07f00f13", # li t5, 0x7f
    "00f49263", # bne t4, t5, 4 (fail)
    "0080006f", # j 8 (pass)
    "00100513", # fail: li a0, 1
    "0040006f", # j 4 (end)
    "00000513", # pass: li a0, 0
    "00100073", # end: ebreak
    "0000006f"  # j 0 (end)
]

with open("program.hex", "w") as f:
    f.write(assemble_to_hex(lb_test_code))
