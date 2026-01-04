module risc_core_top(
    input clk,
    input rst,
    input start
    );
wire [63:0]alu_out;
wire [31:0]a_in, b_in;
wire [5:0]alu_func;
wire [4:0]alu_shamt;    
    
risc_core CORE(clk, rst, core_enable, pc_init, alu_out, alu_carry, a_in, b_in, alu_func, alu_shamt, halted);
risc_fsm FSM(clk, rst, start, halted, core_enable, pc_init);
risc_alu ALU(rst, a_in, b_in, alu_func, alu_shamt, alu_out[31:0], alu_out[63:32], alu_carry);

endmodule
