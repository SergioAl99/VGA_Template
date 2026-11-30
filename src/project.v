/*
 * Tiny Tapeout VGA Playground - Sistema solar hibrido animado
 *
 * Dibuja sin etiquetas: sol, panel solar, inversor, bateria,
 * torre electrica, casa y caminos de corriente animados.
 * Mantener gamepad_pmod.v y hvsync_generator.v SIN CAMBIOS.
 *
 * Controles (cada pulsacion alterna un estado):
 * A=sol, B=red, X=bateria disponible, Y=luz de la casa,
 * L=permitir bateria, R=bateria llena, SELECT=excedente,
 * START=reiniciar.
 */
`default_nettype none

module tt_um_vga_example (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;
    wire _unused = &{ena, ui_in[7], ui_in[3:0], uio_in};

    wire hs, vs, video_on;
    wire [9:0] px, py;
    reg [1:0] R, G, B;

    assign uo_out = {hs, B[0], G[0], R[0], vs, B[1], G[1], R[1]};

    hvsync_generator vga (
        .clk(clk), .reset(~rst_n),
        .hsync(hs), .vsync(vs),
        .display_on(video_on), .hpos(px), .vpos(py)
    );

    wire a, b, x, y, l, r, sel, start;
    gamepad_pmod_single pad (
        .rst_n(rst_n), .clk(clk),
        .pmod_data(ui_in[6]), .pmod_clk(ui_in[5]),
        .pmod_latch(ui_in[4]),
        .a(a), .b(b), .x(x), .y(y), .l(l), .r(r),
        .select(sel), .start(start),
        .up(), .down(), .left(), .right()
    );

    // -------------------- LOGICA DEL SISTEMA --------------------
    reg sol, red_ok, bat_ok, luz, usar_bat, bat_llena, excedente;
    reg [6:0] antes;
    wire [6:0] botones = {sel, r, l, y, x, b, a};

    // 0 = apagado; 1 = solar; 2 = bateria; 3 = red; 4 = cambio
    reg [2:0] fuente;
    wire [2:0] deseada = !luz ? 3'd0 :
                          sol ? 3'd1 :
                          (bat_ok && usar_bat) ? 3'd2 :
                          red_ok ? 3'd3 : 3'd0;
    wire cargar = sol && bat_ok && !bat_llena;
    wire exportar = sol && red_ok && bat_llena && excedente;
    wire casa_on = luz && (fuente == 1 || fuente == 2 || fuente == 3);
    wire solar_flujo = sol && ((fuente == 1) || cargar || exportar);
    wire bat_sube = fuente == 2;
    wire bat_baja = cargar;
    wire red_entra = fuente == 3;
    wire red_sale = exportar;

    reg [4:0] pausa;
    reg [7:0] cuadro;
    wire un_cuadro = (px == 10'd0 && py == 10'd0);

    always @(posedge clk) begin
        if (!rst_n || start) begin
            sol        <= 1'b1;
            red_ok     <= 1'b1;
            bat_ok     <= 1'b1;
            luz        <= 1'b1;
            usar_bat   <= 1'b1;
            bat_llena  <= 1'b0;
            excedente  <= 1'b0;
            antes      <= 7'd0;
            fuente     <= 3'd1;
            pausa      <= 5'd0;
            cuadro     <= 8'd0;
        end else begin
            antes <= botones;
            if (a && !antes[0]) sol       <= ~sol;
            if (b && !antes[1]) red_ok    <= ~red_ok;
            if (x && !antes[2]) bat_ok    <= ~bat_ok;
            if (y && !antes[3]) luz       <= ~luz;
            if (l && !antes[4]) usar_bat  <= ~usar_bat;
            if (r && !antes[5]) bat_llena <= ~bat_llena;
            if (sel && !antes[6]) excedente <= ~excedente;

            if (un_cuadro) begin
                cuadro <= cuadro + 1'b1;
                if (fuente == 3'd4) begin
                    if (pausa == 5'd14) begin
                        fuente <= deseada;
                        pausa <= 5'd0;
                    end else pausa <= pausa + 1'b1;
                end else if (fuente != deseada) begin
                    fuente <= 3'd4;
                    pausa <= 5'd0;
                end
            end
        end
    end

    // -------------------- DIBUJO VGA --------------------
    // Colores RGB: {RR, GG, BB}, 2 bits por canal.
    localparam [5:0]
        FONDO    = 6'b000001,
        SOMBRA   = 6'b010101,
        AZUL_OSC = 6'b000110,
        AZUL     = 6'b001011,
        CELESTE  = 6'b011111,
        ACERO    = 6'b101010,
        BLANCO   = 6'b111111,
        GRIS     = 6'b101011,
        AMARILLO = 6'b111100,
        NARANJA  = 6'b111000,
        ROJO     = 6'b110000,
        VERDE    = 6'b001100,
        MENTA    = 6'b011101,
        CORAL    = 6'b111001;

    function rect;
        input integer x0, y0, w, h;
        begin
            rect = (px >= x0) && (px < x0+w) &&
                   (py >= y0) && (py < y0+h);
        end
    endfunction

    // Una pequena constelacion decorativa repetida en el fondo.
    wire estrellas =
        ((px[6:0] == 7'd21) && (py[6:0] == 7'd19)) ||
        ((px[6:0] == 7'd103) && (py[6:0] == 7'd65)) ||
        ((px[6:0] == 7'd67) && (py[6:0] == 7'd114));

    // Sol: disco cuadrado con rayos, estilo pixel art.
    wire rayos =
        rect(120,27,8,18) || rect(120,111,8,17) ||
        rect(72,73,19,8) || rect(155,73,19,8) ||
        rect(90,43,12,8) || rect(146,43,12,8) ||
        rect(90,102,12,8) || rect(146,102,12,8);
    wire disco = rect(105,53,38,48) || rect(96,63,56,28);

    // Panel inclinado: cada fila se corre a la izquierda.
    wire [9:0] desplazamiento = (py - 10'd152) >> 3;
    wire [9:0] inicio_panel = 10'd85 - desplazamiento;
    wire en_panel = (py >= 10'd152 && py < 10'd225 &&
                     px >= inicio_panel && px < inicio_panel + 10'd145);
    wire [7:0] pcx = px - inicio_panel;
    wire [7:0] pcy = py - 10'd152;
    wire rejilla = pcx == 8'd24 || pcx == 8'd48 ||
                   pcx == 8'd72 || pcx == 8'd96 || pcx == 8'd120 ||
                   pcy == 8'd18 || pcy == 8'd36 || pcy == 8'd54;
    wire [9:0] marco_inicio = 10'd80 - ((py - 10'd147) >> 3);
    wire marco_panel = (py >= 10'd147 && py < 10'd230 &&
                        px >= marco_inicio && px < marco_inicio + 10'd155);
    wire soporte_panel = rect(137,224,9,26) || rect(112,248,58,6);

    // Torre electrica: barras y diagonales simples.
    wire torre_barras =
        rect(520,90,6,136) || rect(504,106,39,5) ||
        rect(476,129,94,7) || rect(489,166,69,6) ||
        rect(500,202,48,5) || rect(506,225,35,6);
    wire [9:0] td = py - 10'd110;
    wire torre_v = py >= 10'd110 && py < 10'd156 &&
        (px == 10'd523 - (td >> 1) || px == 10'd523 + (td >> 1));
    wire [9:0] te = py - 10'd165;
    wire torre_patas = py >= 10'd165 && py < 10'd228 &&
        (px == 10'd523 - (te >> 2) || px == 10'd523 + (te >> 2));
    wire torre = torre_barras || torre_v || torre_patas;

    // Inversor en el centro.
    wire inv_borde = rect(278,160,91,122);
    wire inv_caja = rect(283,166,81,108);
    wire inv_arriba = rect(289,170,69,14);
    wire inv_pantalla = rect(295,196,57,44);
    wire inv_adentro = rect(301,202,45,32);
    wire inv_onda = rect(307,216,9,4) || rect(316,210,6,6) ||
                    rect(322,210,9,4) || rect(331,205,4,9);
    wire inv_boton = rect(304,250,9,9);
    wire inv_ventilas = rect(328,249,28,3) ||
                        rect(328,256,28,3) || rect(328,263,28,3);

    // Bateria rectangular, bornes y nivel de carga.
    wire bat_marco = rect(171,339,111,81);
    wire bat_cuerpo = rect(176,345,101,69);
    wire bat_bornes = rect(189,332,19,8) || rect(248,332,19,8);
    wire bat_nivel = rect(193,382,68,15);
    wire bat_carga = rect(196,385,59,9);
    wire rayo_bat = rect(221,357,16,5) || rect(216,362,16,8) ||
                     rect(225,370,14,6);
    // Rayas cruzadas en la bateria, sin caracteres de texto.
    wire bat_led = rect(181,351,7,7);

    // Casa: techo triangular, chimenea, fachada, puertas y ventanas.
    wire [9:0] dist_techo = (px >= 518) ? (px - 10'd518) : (10'd518 - px);
    wire techo = py >= 10'd270 && py < 10'd323 &&
                 dist_techo <= ((py - 10'd270) << 1);
    wire chimenea = rect(552,273,18,36);
    wire casa_pared = rect(443,320,151,105);
    wire casa_base = rect(433,422,172,9);
    wire puerta = rect(508,367,32,58);
    wire pomo = rect(533,396,4,4);
    wire ventana_izq = rect(464,352,34,33);
    wire ventana_der = rect(550,352,28,33);
    wire cruz_ventanas = rect(480,352,3,33) || rect(464,367,34,3) ||
                         rect(563,352,3,33) || rect(550,367,28,3);
    wire foco_casa = rect(516,334,10,13) || rect(519,347,4,5);
    wire humo = rect(566,255,4,9) || rect(559,245,4,6);

    // Conexiones fisicas: cables se dibujan primero y luego los objetos.
    wire cable_solar = rect(222,201,57,7);
    wire cable_red = rect(369,172,152,7) || rect(369,176,7,33);
    wire cable_bateria = rect(228,293,96,7) ||
                         rect(316,273,8,27) || rect(228,293,8,47);
    wire cable_casa = rect(367,235,60,7) ||
                      rect(420,235,7,109) || rect(420,337,26,7);

    // Puntos luminosos en movimiento. No emplean ROM ni imagenes.
    wire [3:0] fx = px[3:0] - cuadro[3:0]; // derecha
    wire [3:0] ix = px[3:0] + cuadro[3:0]; // izquierda
    wire [3:0] fy = py[3:0] - cuadro[3:0]; // abajo
    wire [3:0] iy = py[3:0] + cuadro[3:0]; // arriba
    wire punto_derecha = (fx < 4'd5);
    wire punto_izquierda = (ix < 4'd5);
    wire punto_abajo = (fy < 4'd5);
    wire punto_arriba = (iy < 4'd5);

    wire flujo_solar = solar_flujo && cable_solar && punto_derecha;
    wire flujo_red_entrada = red_entra &&
        ((rect(369,172,152,7) && punto_izquierda) ||
         (rect(369,176,7,33) && punto_abajo));
    wire flujo_red_salida = red_sale &&
        ((rect(369,172,152,7) && punto_derecha) ||
         (rect(369,176,7,33) && punto_arriba));
    wire flujo_bat_descarga = bat_sube &&
        ((rect(228,293,96,7) && punto_derecha) ||
         (rect(316,273,8,27) && punto_arriba) ||
         (rect(228,293,8,47) && punto_arriba));
    wire flujo_bat_carga = bat_baja &&
        ((rect(228,293,96,7) && punto_izquierda) ||
         (rect(316,273,8,27) && punto_abajo) ||
         (rect(228,293,8,47) && punto_abajo));
    wire flujo_casa = casa_on &&
        ((rect(367,235,60,7) && punto_derecha) ||
         (rect(420,235,7,109) && punto_abajo) ||
         (rect(420,337,26,7) && punto_derecha));

    // Elegir color del pixel por capas.
    reg [5:0] pixel;
    always @* begin
        pixel = FONDO;
        if (video_on) begin
            // Fondo y suelo.
            if (rect(0,278,640,202)) pixel = AZUL_OSC;
            if (estrellas) pixel = SOMBRA;
            if (rect(0,442,640,4)) pixel = SOMBRA;
            if (rect(0,452,640,2)) pixel = SOMBRA;

            // Cables inactivos.
            if (cable_solar || cable_red || cable_bateria || cable_casa)
                pixel = SOMBRA;
            // Corriente, visible cuando fluye hacia la carga correcta.
            if (flujo_solar) pixel = AMARILLO;
            if (flujo_red_entrada) pixel = CELESTE;
            if (flujo_red_salida) pixel = VERDE;
            if (flujo_bat_descarga) pixel = MENTA;
            if (flujo_bat_carga) pixel = AMARILLO;
            if (flujo_casa) pixel = casa_on ? AMARILLO : SOMBRA;

            // Sol y rayos.
            if (rayos) pixel = sol ? NARANJA : SOMBRA;
            if (disco) pixel = sol ? AMARILLO : SOMBRA;
            if (rect(108,65,29,6)) pixel = sol ? BLANCO : SOMBRA;

            // Base del panel, soporte y celdas.
            if (soporte_panel) pixel = ACERO;
            if (marco_panel) pixel = ACERO;
            if (en_panel) pixel = sol ? AZUL : AZUL_OSC;
            if (en_panel && ((pcx[5] ^ pcy[5]) == 1'b1))
                pixel = sol ? 6'b001110 : AZUL_OSC;
            if (en_panel && rejilla) pixel = CELESTE;
            if (en_panel && (pcx < 8'd3 || pcx > 8'd140))
                pixel = BLANCO;

            // Torre (puede apagarse visualmente).
            if (torre) pixel = red_ok ? CELESTE : SOMBRA;
            if (rect(468,128,109,3) || rect(484,165,79,3))
                pixel = red_ok ? BLANCO : SOMBRA;

            // Inversor e indicador de fuente (sin letras).
            if (inv_borde) pixel = SOMBRA;
            if (inv_caja) pixel = GRIS;
            if (inv_arriba) pixel = BLANCO;
            if (inv_pantalla) pixel = ACERO;
            if (inv_adentro) pixel = AZUL_OSC;
            if (inv_onda) pixel = (fuente == 3'd1) ? AMARILLO :
                                   (fuente == 3'd2) ? MENTA :
                                   (fuente == 3'd3) ? CELESTE :
                                   (fuente == 3'd4) ? ROJO : SOMBRA;
            if (inv_boton) pixel = casa_on ? VERDE : ROJO;
            if (inv_ventilas) pixel = SOMBRA;
            if (rect(299,181,45,4)) pixel = ACERO;

            // Bateria y nivel de carga.
            if (bat_marco || bat_bornes) pixel = BLANCO;
            if (bat_cuerpo) pixel = bat_ok ? ACERO : SOMBRA;
            if (bat_nivel) pixel = AZUL_OSC;
            if (bat_carga) pixel = (!bat_ok) ? SOMBRA :
                                   bat_llena ? MENTA : VERDE;
            if (rayo_bat) pixel = bat_ok ? AMARILLO : SOMBRA;
            if (bat_led) pixel = bat_ok ? MENTA : ROJO;
            // Indicador de carga animado (barra intermitente).
            if (cargar && rect(193,402,68,5) && cuadro[3]) pixel = AMARILLO;

            // Casa: chimenea, tejado, paredes y ventanas iluminadas.
            if (humo) pixel = casa_on ? ACERO : SOMBRA;
            if (chimenea) pixel = CORAL;
            if (casa_pared) pixel = BLANCO;
            if (rect(450,326,137,6)) pixel = ACERO;
            if (techo) pixel = CORAL;
            if (techo && (dist_techo + 10'd8 >= ((py - 10'd270) << 1)))
                pixel = NARANJA;
            if (casa_base) pixel = ACERO;
            if (ventana_izq || ventana_der)
                pixel = casa_on ? AMARILLO : AZUL_OSC;
            if (cruz_ventanas) pixel = ACERO;
            if (puerta) pixel = AZUL_OSC;
            if (pomo) pixel = AMARILLO;
            if (foco_casa) pixel = casa_on ? AMARILLO : ACERO;
            if (casa_on && rect(513,331,16,2)) pixel = BLANCO;

            // Punto que parpadea durante la transferencia.
            if (fuente == 3'd4 && cuadro[3] && rect(356,251,7,7))
                pixel = ROJO;
        end else begin
            pixel = 6'b000000;
        end
    end

    always @(posedge clk) begin
        if (!rst_n) {R, G, B} <= 6'b0;
        else {R, G, B} <= pixel;
    end
endmodule

`default_nettype wire

