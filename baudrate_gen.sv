module baudrate_gen #(
    parameter CLK_FREQ  = 12_000_000,
    parameter BAUD_RATE = 9600
)(
    input  logic clk,
    input  logic rst_n,
    output logic tx_tick  // Xung enable cho TX
);
    localparam int TX_LIMIT = CLK_FREQ / BAUD_RATE;
    logic [$clog2(TX_LIMIT)-1:0] tx_count;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx_count <= '0;
            tx_tick  <= 1'b0;
        end else if (tx_count == TX_LIMIT - 1) begin
            tx_count <= '0;
            tx_tick  <= 1'b1;
        end else begin
            tx_count <= tx_count + 1'b1;
            tx_tick  <= 1'b0;
        end
    end
endmodule
