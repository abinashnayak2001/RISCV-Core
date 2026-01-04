`include "risc_core_defs.v"

module risc_alu(
    input rst,
    input [31:0] a_in, b_in,
    input [5:0]func,
    input [4:0]sh_amt,
    output [31:0]alu_out_LSB,
    output [31:0]alu_out_MSB,
    output carry_out
    );
reg [63:0]out;
reg carry;
reg [5:0]i;

always@(*)
begin
    if(rst)
    begin
        out[31:0] = 32'b0;
        out[63:32] = 32'b0;
        carry = 1'b0;
        i = 6'b0;
    end
    else begin
    case(func)
    `ALU_ADD :  begin                               // Overflow detected 
                    {out[32:0]} = {a_in[31],a_in} + {b_in[31],b_in};
                    out[63:33] = 31'b0;   
                    carry = 1'b0;
                    /*if(a_in >0 && b_in >0 && out[31:0]<0)
                        out[31:0] = 32'b0;
                    else if(a_in <0 && b_in <0 && out[31:0]>0)
                        out[31:0] = 32'b0;
                    else
                        out[31:0] = out[31:0];*/
                    if(out[32]!=out[31])        // If Overflow is true
                        out[32:0] = 33'b0;
                    else
                    begin
                        out[31:0] = out[31:0];
                        out[32] = 1'b0;
                    end
                end
    `ALU_SUB :  begin                               
                    {out[32:0]} = {a_in[31],a_in} - {b_in[31],b_in}; 
                    out[63:33] = 31'b0;  
                    carry = 1'b0;
                    /*if(a_in >0 && b_in <0 && out[31:0]<0)
                        out[31:0] = 32'b0;
                    else if(a_in <0 && b_in >0 && out[31:0]>0)
                        out[31:0] = 32'b0;
                    else
                        out[31:0] = out[31:0];*/
                    if(out[32]!=out[31])
                        out[32:0] = 33'b0;
                    else
                    begin
                        out[31:0] = out[31:0];
                        out[32] = 1'b0;
                    end  
                end  
    `ALU_ADDU : begin                               // No overflow detection
                    {carry,out[31:0]} = a_in + b_in; 
                    out[63:32] = 32'b0;     
                end
    `ALU_SUBU : begin                               
                    {carry,out[31:0]} = a_in - b_in; 
                    out[63:32] = 32'b0;      
                end
    `ALU_MUL :  begin                               
                    out = a_in * b_in;   
                    carry = 1'b0;                  
                end
    `ALU_DIV :  begin                                
                    out[31:0] = a_in / b_in;
                    out[63:32] = a_in%b_in;
                    carry = 1'b0;
                end
    `ALU_AND :  begin
                    out[31:0] = a_in & b_in;
                    out[63:32] = 32'b0;
                    carry = 1'b0;
                end
    `ALU_OR :   begin
                    out[31:0] = a_in | b_in;
                    out[63:32] = 32'b0;
                    carry = 1'b0;
                end
    `ALU_INV :  begin
                    out[31:0] = ~a_in;
                    out[63:32] = 32'b0;
                    carry = 1'b0;
                end  
    `ALU_NAND : begin
                    out[31:0] = ~(a_in & b_in);
                    out[63:32] = 32'b0;
                    carry = 1'b0;
                end 
    `ALU_NOR :  begin
                    out[31:0] = ~(a_in | b_in);
                    out[63:32] = 32'b0;
                    carry = 1'b0;
                end
    `ALU_XOR :  begin
                    out[31:0] = a_in ^ b_in;
                    out[63:32] = 32'b0;
                    carry = 1'b0;
                end
    `ALU_SEQ :  begin
                    if(a_in == b_in)
                    begin
                        out[31:0] = 32'hffffffff;
                        out[63:32] = 32'b0;
                        carry = 1'b0;
                    end
                    else
                    begin
                        out[31:0] = 32'b0;
                        out[63:32] = 32'b0;
                        carry = 1'b0;
                    end
                end
    `ALU_SLT :  begin
                    if(a_in < b_in)
                    begin
                        out[31:0] = 32'hffffffff;
                        out[63:32] = 32'b0;
                        carry = 1'b0;
                    end
                    else
                    begin
                        out[31:0] = 32'b0;
                        out[63:32] = 32'b0;
                        carry = 1'b0;
                    end
                end
    `ALU_SLE :  begin
                    if(a_in <= b_in)
                    begin
                        out[31:0] = 32'hffffffff;
                        out[63:32] = 32'b0;
                        carry = 1'b0;
                    end
                    else
                    begin
                        out[31:0] = 32'b0;
                        out[63:32] = 32'b0;
                        carry = 1'b0;
                    end
                end
    `ALU_LSHT : begin
                    out = a_in<<sh_amt;
                    carry = 1'b0;
                end
    `ALU_LROT : begin
                    out[31:0] = a_in;
                    out[63:32] = 32'b0;
                    carry = 1'b0;
                    for(i=0; i<sh_amt; i=i+1)
                    begin
                        out[31:0] = {out[30:0],out[31]};
                    end
                end
    `ALU_RSHT : begin
                    out[31:0] = a_in>>sh_amt;
                    out[63:32] = 32'b0;
                    carry = 1'b0;
                end
    `ALU_RROT : begin
                    out[31:0] = a_in;
                    out[63:32] = 32'b0;
                    carry = 1'b0;
                    for(i=0; i<sh_amt; i=i+1)
                    begin
                        out[31:0] = {out[0],out[31:1]};
                    end
                end 
    `ALU_LSHA : begin
                    out = {{32{a_in[31]}},a_in};
                    out = {out[63],(out[62:0]<<sh_amt)};
                    carry = 1'b0;
                end
    `ALU_RSHA : begin
                    out[31:0] = a_in;
                    out[63:32] = 32'b0;
                    carry = 1'b0;
                    for(i=0; i<sh_amt; i=i+1)
                    begin
                        out[31:0] = {out[31],out[31:1]};
                    end
                end
    default :   begin
                    out[31:0] = 32'b0;
                    out[63:32] = 32'b0;
                    carry = 1'b0;
                    $display("INVALID ALU OPERATION.....");
                end
    endcase
    end
end   

assign alu_out_LSB = out[31:0];
assign alu_out_MSB = out[63:32];
assign carry_out = carry;
endmodule
