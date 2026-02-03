module morse_fsm (
    input  wire clk,
    input  wire rst_n,
    input  wire dot_pulse,
    input  wire dash_pulse,

    output reg  uart_send,
    output reg [7:0] uart_data
);

    // =======================
    // Timing parameters
    // =======================
    localparam DOT_MS  = 300;
    localparam CLK_MS  = 12000;
    localparam THREE_T = 3 * DOT_MS;
    localparam SEVEN_T = 7 * DOT_MS;

    // =======================
    // FSM states
    // =======================
    localparam S_IDLE       = 2'd0;
    localparam S_IN_CHAR    = 2'd1;
    localparam S_SEND_CHAR  = 2'd2;
    localparam S_SEND_SPACE = 2'd3;

    reg [1:0] state, next_state;

    // =======================
    // 1ms tick generator
    // =======================
    reg [13:0] clk_div;
    wire tick_1ms = (clk_div == CLK_MS-1);

    always @(posedge clk or negedge rst_n)
        if (!rst_n) clk_div <= 0;
        else clk_div <= tick_1ms ? 0 : clk_div + 1;

    // =======================
    // Edge detection
    // =======================
    reg dot_r, dash_r;
    wire dot_edge  = dot_r  && !dot_pulse;
    wire dash_edge = dash_r && !dash_pulse;

    always @(posedge clk) begin
        dot_r  <= dot_pulse;
        dash_r <= dash_pulse;
    end

    // =======================
    // Morse buffer
    // =======================
    reg [5:0] morse_code;
    reg [2:0] morse_len;

    reg [15:0] timer_cnt;// bộ đếm thời gian chờ nút nhấn để gửi kí tự tối đa 65536 ms(~65s)
    reg last_was_char;

    // =======================
    // Next-state logic
    // =======================
    always @(*) begin
        next_state = state;
        case (state)
            S_IDLE:
                if (dot_edge || dash_edge)
                    next_state = S_IN_CHAR;
                else if (last_was_char && timer_cnt >= SEVEN_T)
                    next_state = S_SEND_SPACE;

            S_IN_CHAR:
				// ================= FIX QUAN TRỌNG =================
                // Chỉ kết thúc ký tự khi:
                //  - Đã timeout 3T
                //  - KHÔNG có dot_edge / dash_edge mới
                if (timer_cnt >= THREE_T && !dot_edge && !dash_edge)
                    next_state = S_SEND_CHAR;

            S_SEND_CHAR,
            S_SEND_SPACE:
                next_state = S_IDLE;
        endcase
    end

    // =======================
    // Sequential logic
    // =======================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            timer_cnt <= 0;
            morse_len <= 0;
            morse_code <= 0;
            uart_send <= 0;
            uart_data <= 0;
            last_was_char <= 0;
        end else begin
            state <= next_state;
            uart_send <= 0;

            // Timer handling
            if (dot_edge || dash_edge)
                timer_cnt <= 0;
            else if (tick_1ms)
                timer_cnt <= timer_cnt + 1;//dung de xet dieu kien 3T 7T . pham vi [0-~1000

            case (state)
						S_IDLE: begin
                    // Nếu phát hiện cạnh ngay tại IDLE, nạp dữ liệu đầu tiên luôn
                    if (dot_edge) begin
                        morse_code <= {morse_code[4:0], 1'b0};
                        morse_len <= 1;
                    end else if (dash_edge) begin
                        morse_code <= {morse_code[4:0], 1'b1};
                        morse_len <= 1;
                    end else begin
                        // Nếu không có nhấn nút, giữ buffer sạch
                        morse_len <= 0;
                        morse_code <= 0;
                    end
                end

                S_IN_CHAR: begin
                    if (dot_edge && morse_len < 5) begin
                        morse_code <= {morse_code[4:0], 1'b0};
                        morse_len  <= morse_len + 1;
                        timer_cnt  <= 0;
                    end
                    else if (dash_edge && morse_len < 5) begin
                        morse_code <= {morse_code[4:0], 1'b1};
                        morse_len  <= morse_len + 1;
                        timer_cnt  <= 0;
                    end
                end

                S_SEND_CHAR: begin
                    uart_send <= 1'b1;
                    uart_data <= decode_morse(morse_len, morse_code);
                    last_was_char <= 1'b1;
                    timer_cnt <= 0;
                end

                S_SEND_SPACE: begin
                    uart_send <= 1'b1;
                    uart_data <= 8'h20;
                    last_was_char <= 1'b0;
                    timer_cnt <= 0;
                end
            endcase
        end
    end

    // =======================
    // Morse LUT
    // =======================
    function [7:0] decode_morse;
        input [2:0] len;
        input [5:0] code;
        begin
            case ({len, code})

                9'b001_000000: decode_morse = "E";
                9'b001_000001: decode_morse = "T";

                9'b010_000001: decode_morse = "A";
                9'b010_000010: decode_morse = "N";
                9'b010_000000: decode_morse = "I";
                9'b010_000011: decode_morse = "M";

                9'b011_000100: decode_morse = "D";
                9'b011_000010: decode_morse = "R";
                9'b011_000000: decode_morse = "S";
                9'b011_000001: decode_morse = "U";
                9'b011_000110: decode_morse = "G";
                9'b011_000111: decode_morse = "O";
                9'b011_000101: decode_morse = "K";
                9'b011_000011: decode_morse = "W";

                9'b100_000000: decode_morse = "H";
                9'b100_000001: decode_morse = "V";
                9'b100_000100: decode_morse = "L";
                9'b100_000110: decode_morse = "P";
                9'b100_001000: decode_morse = "B";
                9'b100_001010: decode_morse = "C";
                9'b100_001001: decode_morse = "X";
                9'b100_001011: decode_morse = "Y";
                9'b100_001100: decode_morse = "Z";
                9'b100_001101: decode_morse = "Q";
                9'b100_000010: decode_morse = "F";
                9'b100_000111: decode_morse = "J";

                default: decode_morse = "?";
            endcase
        end
    endfunction

endmodule
