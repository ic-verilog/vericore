import sys

def bin_to_hex(bin_file, hex_file):
    with open(bin_file, 'rb') as f:
        data = f.read()
    
    with open(hex_file, 'w') as f:
        # Based on tb/verim_uvm_top.sv:
        # reg [31:0] temp_mem [0:32767];
        
        for i in range(32768):
            if (i*4) < len(data):
                chunk = data[i*4 : i*4+4]
                if len(chunk) < 4:
                    chunk = chunk + b'\x00' * (4 - len(chunk))
                val = int.from_bytes(chunk, 'little')
            else:
                val = 0x00000013 # NOP
            f.write(f"{val:08x}\n")

if __name__ == "__main__":
    if len(sys.argv) == 3:
        bin_to_hex(sys.argv[1], sys.argv[2])
    else:
        bin_to_hex("load_store_test.bin", "program.hex")
