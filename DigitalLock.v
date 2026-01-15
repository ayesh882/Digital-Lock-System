module DigitalLock(
    input CLOCK_50,
    input [3:0] SW,       // one digit input
    input KEY0,           // enter/advance digit
    input KEY1,           // reset
    input SW4,            // backspace
    output [6:0] HEX0,
    output [6:0] HEX1,
    output [6:0] HEX2,
    output [6:0] HEX3,
    output [6:0] HEX4,
    output [6:0] HEX5,
    output reg [9:0] LEDR
);

    //PASSWORD
	 
    parameter [3:0] PASS0 = 4'd1;
    parameter [3:0] PASS1 = 4'd2;
    parameter [3:0] PASS2 = 4'd3;
    parameter [3:0] PASS3 = 4'd4;

    //User Entry Data
	 reg [3:0] entry [0:3];
    reg [1:0] index = 0;          // 0=HEX3, 1=HEX2, 2=HEX1, 3=HEX0

    // EDGE DETECTION
    reg prev_key0 = 1;
    reg prev_sw4  = 0;

    // UNLOCKED OR LOCKED STATE
    reg [7:0] wrong_count = 0;
    reg unlocked = 0;

    // Flash on Wrong Attempts
    reg flashing = 0;
    reg [23:0] flash_timer = 0;

    // ACTIVE HEX BLINK TIMER (always running)
    reg [22:0] blink_timer = 0;
    always @(posedge CLOCK_50)
        blink_timer <= blink_timer + 1;

    wire blink = blink_timer[22];   // ~3 Hz blink

    // MAIN LOGIC
    always @(posedge CLOCK_50) begin
        prev_key0 <= KEY0;
        prev_sw4  <= SW4;

        // RESET BUTTON Uses activelow)
        if (!KEY1) begin
            index <= 0;
            entry[0] <= 0;
            entry[1] <= 0;
            entry[2] <= 0;
            entry[3] <= 0;
            wrong_count <= 0;
            unlocked <= 0;
            flashing <= 0;
            flash_timer <= 0;
        end else begin

            //Flash timer when wrong answer inputted
				
				if (flashing) begin
                flash_timer <= flash_timer + 1;

                if (flash_timer > 24'd5_000_000) begin
                    flashing <= 0;
                    flash_timer <= 0;

                    // reset entry after wrong attempt
                    entry[0] <= 0;
                    entry[1] <= 0;
                    entry[2] <= 0;
                    entry[3] <= 0;
                    index <= 0;
                end
            end

            // Back space (SW4 Edge up)
            if (SW4 && !prev_sw4 && !flashing) begin
                if (index > 0)
                    index <= index - 1;
            end

            // LIVE DIGIT DISPLAY
            if (!flashing)
                entry[index] <= SW;

            // ENTER BUTTON (falling edge)
            if (!KEY0 && prev_key0 && !flashing) begin

                if (index < 3) begin
                    index <= index + 1;

                end else begin
                    // CHECK PASSWORD
                    if (entry[0] == PASS0 &&
                        entry[1] == PASS1 &&
                        entry[2] == PASS2 &&
                        entry[3] == PASS3) begin
                        
                        unlocked <= 1;
                        flashing <= 0;

                    end else begin
                        unlocked <= 0;
                        flashing <= 1;
                        flash_timer <= 0;
                        wrong_count <= wrong_count + 1;
                    end

                    index <= 0;
                end
            end
        end
    end

    // LED LOGIC
    always @(*) begin
        if (unlocked)
            LEDR = 10'b1111111111;// keep off at start
        else if (flashing)
            LEDR = flash_timer[21] ? 10'b1111111111 : 10'b0;
        else
            LEDR = 10'b0;
    end

    // Active HEX blink
    wire [3:0] h3 = (index == 0 && !flashing && blink) ? 4'd15 : entry[0];
    wire [3:0] h2 = (index == 1 && !flashing && blink) ? 4'd15 : entry[1];
    wire [3:0] h1 = (index == 2 && !flashing && blink) ? 4'd15 : entry[2];
    wire [3:0] h0 = (index == 3 && !flashing && blink) ? 4'd15 : entry[3];

    hex7 disp0(h0, HEX0);
    hex7 disp1(h1, HEX1);
    hex7 disp2(h2, HEX2);
    hex7 disp3(h3, HEX3);

    // WRONG ATTEMPT COUNTER ON HEX4 / HEX5
    hex7 disp4(wrong_count % 10, HEX4);
    hex7 disp5(wrong_count / 10, HEX5);

endmodule


// 7-SEG DECODER
module hex7(input [3:0] d, output reg [6:0] seg);
    always @(*) begin
        case (d)
            4'd0: seg = 7'b1000000;
            4'd1: seg = 7'b1111001;
            4'd2: seg = 7'b0100100;
            4'd3: seg = 7'b0110000;
            4'd4: seg = 7'b0011001;
            4'd5: seg = 7'b0010010;
            4'd6: seg = 7'b0000010;
            4'd7: seg = 7'b1111000;
            4'd8: seg = 7'b0000000;
            4'd9: seg = 7'b0010000;
            default: seg = 7'b1111111;
        endcase
    end
endmodule