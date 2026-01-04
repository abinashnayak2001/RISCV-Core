module risc_fsm(
    input clk,
    input rst,
    input start,
    input halted,
    output reg core_enable, pc_init
    );
parameter IDLE = 2'b00, INIT = 2'b01, PROCESS = 2'b10;
reg [1:0]state, next_state;

always@(posedge clk)
begin
    if(rst)
        state <= IDLE;
    else
        state <= next_state;
end

always@(*)
begin
    case(state)
    IDLE :      begin
                    pc_init = 1'b0;
                    core_enable = 1'b0;
                    if(start)
                        next_state = INIT;
                    else 
                        next_state = IDLE;
                end
    INIT :      begin
                    pc_init = 1'b1;
                    core_enable = 1'b0;
                    next_state = PROCESS;
                end
    PROCESS :   begin
                    pc_init = 1'b0;
                    core_enable = 1'b1;
                    if(halted)
                        next_state = IDLE;
                    else
                        next_state = PROCESS;
                end
    default :   begin
                    pc_init = 1'b0;
                    core_enable = 1'b0;
                    next_state = IDLE;
                end
    endcase
end
endmodule
