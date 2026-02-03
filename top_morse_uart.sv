module top_morse_uart (
    input  logic clk,     // 12MHz
    input  logic rst_n,
    input  logic sw1,     // Nút Dot (Chấm)
    input  logic sw2,     // Nút Dash (Gạch)
    output logic uart_tx_out,
    output logic system_busy
);

    // --- Các đường tín hiệu nội bộ ---
    logic dot_clean, dash_clean;
    logic [7:0] morse_ascii;
    logic morse_valid;
    
    logic [7:0] fifo_dout;
    logic fifo_empty, fifo_full, fifo_rd_en;
    logic [4:0] fifo_count;

    logic tx_tick;

    // 1. Khử nhiễu nút nhấn (Debounce)
    button_debounce_fsm u_deb_dot (
        .clk(clk), .rst_n(rst_n),
        .btn_in(sw1), .btn_out(dot_clean)
    );

    button_debounce_fsm u_deb_dash (
        .clk(clk), .rst_n(rst_n),
        .btn_in(sw2), .btn_out(dash_clean)
    );

    // 2. Bộ giải mã Morse sang ASCII
    morse_fsm u_morse_dec (
        .clk(clk), .rst_n(rst_n),
        .dot_pulse(dot_clean),
        .dash_pulse(dash_clean),
        .uart_send(morse_valid), // Xung wr_en cho FIFO
        .uart_data(morse_ascii)  // Dữ liệu ASCII
    );

    // 3. FIFO SYNC - Bộ đệm trung gian
    // Quan trọng: Morse giải mã xong là đẩy ngay vào đây
    fifo_sync #(
        .DATA_WIDTH(8),
        .FIFO_DEPTH(16)
    ) u_fifo_buffer (
        .clk(clk), .rst_n(rst_n),
        .wr_en(morse_valid),    // Ghi khi Morse giải mã xong
        .din(morse_ascii),
        .full(fifo_full),       // Có thể nối vào LED để báo quá tải
        .rd_en(fifo_rd_en),     // UART TX điều khiển
        .dout(fifo_dout),
        .empty(fifo_empty),
        .fifo_count(fifo_count)
    );

    // 4. Máy phát nhịp Baudrate (9600 bps)
    baudrate_gen #(
        .CLK_FREQ(12_000_000),
        .BAUD_RATE(9600)
    ) u_baud_gen (
        .clk(clk), .rst_n(rst_n),
        .tx_tick(tx_tick)
    );

    // 5. UART TX Advanced (Tích hợp Handshake FIFO)
    uart_tx u_uart_tx (
        .clk(clk), .rst_n(rst_n),
        .tx_tick(tx_tick),
        .fifo_dout(fifo_dout),
        .fifo_empty(fifo_empty),
        .fifo_rd_en(fifo_rd_en),
        .tx_out(uart_tx_out),
        .tx_busy(system_busy)
    );

endmodule
