`include "../../sources_1/new/risc_core_defs.v"

module risc_tb();
reg clk;
reg rst;
reg start;

risc_core_top DUT(clk, rst, start);

initial begin
    clk = 1'b0;
    rst = 1'b0;
    start = 1'b0;
end

always #5 clk = ~clk;

initial begin
    @(negedge clk);
    rst = 1'b1;
    @(negedge clk);
    rst = 1'b0;
    if(`start_addr%4 == 0 && `start_addr != 0)
        $readmemb("assembly_prog.mem",DUT.CORE.instruction_mem,`start_addr);
    else 
        $display("FAILED TO UPDATE INSTRUCTION MEMORY..... CHECK ADDRESS");
    @(negedge clk);
    start = 1'b1;
    @(negedge clk);
    start = 1'b0;
    #300;
    $finish();    
end

endmodule
