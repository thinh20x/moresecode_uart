module button_debounce_fsm (
    input wire clk,       // 12MHz
    input wire rst_n,
    input wire btn_in,    // Nút nhấn thô
    output reg btn_out    // Nút nhấn sạch
);

    
    parameter TICK_MAX = 15_000;
    
    reg [13:0] tick_cnt; 
    wire tick_16x;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) 
            tick_cnt <= 0;
        else if (tick_cnt == TICK_MAX) 
            tick_cnt <= 0;
        else 
            tick_cnt <= tick_cnt + 1;
    end
    
    assign tick_16x = (tick_cnt == TICK_MAX);

    reg [3:0] sample_cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sample_cnt <= 0;
            btn_out    <= 1'b1;
        end else begin

            if (btn_in != btn_out) begin
                if (tick_16x) begin
                    if (sample_cnt == 8) begin
                        btn_out    <= btn_in;
                        sample_cnt <= 0;
                    end else begin
                        sample_cnt <= sample_cnt + 1;
                    end
                end
            end 
            else begin
                sample_cnt <= 0;
            end
        end
    end

endmodule