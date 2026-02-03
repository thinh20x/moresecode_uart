module uart_tx (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       tx_tick,      // Từ Baudrate Gen
    
    // Giao tiếp trực tiếp với FIFO
    input  logic [7:0] fifo_dout,
    input  logic       fifo_empty,
    output logic       fifo_rd_en,
    
    output logic       tx_out,
    output logic       tx_busy
);

    typedef enum logic [2:0] {
        IDLE      = 3'b000,
        RD_FIFO   = 3'b001, // Tạo xung đọc FIFO
        WAIT_FIFO = 3'b010, // Chờ data ổn định (Standard FIFO latency)
        START     = 3'b011, // Gửi Start bit (0)
        DATA      = 3'b100, // Gửi 8-bit data
        STOP      = 3'b101  // Gửi Stop bit (1)
    } state_t;

    state_t state;
    logic [7:0] data_buffer;
    logic [2:0] bit_cnt;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state      <= IDLE;
            tx_out     <= 1'b1;
            tx_busy    <= 1'b0;
            fifo_rd_en <= 1'b0;
            bit_cnt    <= 3'b0;
            data_buffer <= 8'h0;
        end else begin
            case (state)
                IDLE: begin
                    tx_out  <= 1'b1;
                    if (!fifo_empty) begin
                        fifo_rd_en <= 1'b1; // Kích xung đọc
                        tx_busy    <= 1'b1;
                        state      <= RD_FIFO;
                    end else begin
                        tx_busy    <= 1'b0;
                    end
                end

                RD_FIFO: begin
                    fifo_rd_en <= 1'b0;     // Xung rd_en chỉ đúng 1 chu kỳ
                    state      <= WAIT_FIFO;
                end

                WAIT_FIFO: begin
                    // Tại chu kỳ này, data từ FIFO Standard đã hiện diện tại dout
                    data_buffer <= fifo_dout; 
                    state       <= START;
                end

                START: begin
                    if (tx_tick) begin
                        tx_out    <= 1'b0;  // Hạ Start bit
                        bit_cnt   <= 3'b0;
                        state     <= DATA;
                    end
                end

                DATA: begin
                    if (tx_tick) begin
                        tx_out <= data_buffer[bit_cnt];
                        if (bit_cnt == 7)
                            state <= STOP;
                        else
                            bit_cnt <= bit_cnt + 1'b1;
                    end
                end

                STOP: begin
                    if (tx_tick) begin
                        tx_out <= 1'b1;     // Trả về mức cao
                        state  <= IDLE;     // Quay về IDLE check FIFO tiếp
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
