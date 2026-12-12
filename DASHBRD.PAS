program DashBrd;

uses Crt, Screen, Progress, Table, BtnGroup, Alert;

const
  { Bordes simples (iguales en CP437 y CP850) }
  CH_ESQ_SI = #218;
  CH_HORIZ  = #196;
  CH_ESQ_SD = #191;
  CH_VERT   = #179;
  CH_ESQ_II = #192;
  CH_ESQ_ID = #217;
  CH_BLOQUE = #219;
  CH_FLECHA_ARR = #24;
  CH_FLECHA_ABA = #25;

type
  TKpiCard = record
    Titulo: string[14];
    Valor: string[14];
    Detalle: string[14];
    ColorBorde: Byte;
    ColorValor: Byte;
    ColorDetalle: Byte;
  end;

  TDatoPeriodo = record
    Cards: array[1..4] of TKpiCard;
    MetaPct: Integer;
    MargenPct: Integer;
    StockPct: Integer;
    Barras: array[1..7] of Integer; { altura 1..5 }
    TopProd: array[1..3, 1..4] of string[26];
  end;

var
  Scr: TScreen;
  GrpPeriodo: TButtonGroup;
  PrgMeta, PrgMargen, PrgStock: TProgress;
  TblTop: TTable;
  Datos: array[1..3] of TDatoPeriodo;
  PeriodoActual: Integer;
  Tecla: Char;
  Salir: Boolean;

{ ======================== Helpers ======================== }

function RepetirChar(C: Char; N: Integer): string;
var
  S: string;
  I: Integer;
begin
  if N <= 0 then
  begin
    RepetirChar := '';
    Exit;
  end;
  if N > 255 then N := 255;
  S[0] := Chr(N);
  for I := 1 to N do
    S[I] := C;
  RepetirChar := S;
end;

function RellenarDer(S: string; Ancho: Integer): string;
begin
  if Length(S) >= Ancho then
    RellenarDer := Copy(S, 1, Ancho)
  else
    RellenarDer := S + RepetirChar(' ', Ancho - Length(S));
end;

function RellenarIzq(S: string; Ancho: Integer): string;
begin
  if Length(S) >= Ancho then
    RellenarIzq := Copy(S, 1, Ancho)
  else
    RellenarIzq := RepetirChar(' ', Ancho - Length(S)) + S;
end;

{ ======================== Datos de ejemplo ======================== }

procedure CargarDatosIniciales;
begin
  { --- Periodo 1: HOY --- }
  with Datos[1] do
  begin
    Cards[1].Titulo := 'VENTAS HOY';
    Cards[1].Valor := '$ 148.500';
    Cards[1].Detalle := CH_FLECHA_ARR + ' +12% vs ayer';
    Cards[1].ColorBorde := LightCyan;
    Cards[1].ColorValor := White;
    Cards[1].ColorDetalle := LightGreen;

    Cards[2].Titulo := 'TICKETS';
    Cards[2].Valor := '84';
    Cards[2].Detalle := CH_FLECHA_ARR + ' +8% vs ayer';
    Cards[2].ColorBorde := LightGreen;
    Cards[2].ColorValor := White;
    Cards[2].ColorDetalle := LightGreen;

    Cards[3].Titulo := 'TICKET PROM.';
    Cards[3].Valor := '$ 1.768';
    Cards[3].Detalle := CH_FLECHA_ARR + ' +4% vs ayer';
    Cards[3].ColorBorde := Yellow;
    Cards[3].ColorValor := White;
    Cards[3].ColorDetalle := LightCyan;

    Cards[4].Titulo := 'STOCK BAJO';
    Cards[4].Valor := '6 items';
    Cards[4].Detalle := '! Reponer hoy';
    Cards[4].ColorBorde := LightRed;
    Cards[4].ColorValor := Yellow;
    Cards[4].ColorDetalle := LightRed;

    MetaPct := 74;
    MargenPct := 58;
    StockPct := 82;

    Barras[1] := 3; Barras[2] := 4; Barras[3] := 2;
    Barras[4] := 4; Barras[5] := 5; Barras[6] := 3; Barras[7] := 2;

    TopProd[1, 1] := 'Coca-Cola 500ml';  TopProd[1, 2] := 'Bebidas';
    TopProd[1, 3] := '32';               TopProd[1, 4] := '$ 48.000';
    TopProd[2, 1] := 'Alfajor Jorgito';  TopProd[2, 2] := 'Golosinas';
    TopProd[2, 3] := '45';               TopProd[2, 4] := '$ 40.500';
    TopProd[3, 1] := 'Papas Lays 85g';   TopProd[3, 2] := 'Snacks';
    TopProd[3, 3] := '19';               TopProd[3, 4] := '$ 34.200';
  end;

  { --- Periodo 2: SEMANA --- }
  with Datos[2] do
  begin
    Cards[1].Titulo := 'VENTAS SEMANA';
    Cards[1].Valor := '$ 982.400';
    Cards[1].Detalle := CH_FLECHA_ARR + ' +9% sem ant';
    Cards[1].ColorBorde := LightCyan;
    Cards[1].ColorValor := White;
    Cards[1].ColorDetalle := LightGreen;

    Cards[2].Titulo := 'TICKETS';
    Cards[2].Valor := '542';
    Cards[2].Detalle := CH_FLECHA_ARR + ' +5% sem ant';
    Cards[2].ColorBorde := LightGreen;
    Cards[2].ColorValor := White;
    Cards[2].ColorDetalle := LightGreen;

    Cards[3].Titulo := 'TICKET PROM.';
    Cards[3].Valor := '$ 1.812';
    Cards[3].Detalle := CH_FLECHA_ABA + ' -2% sem ant';
    Cards[3].ColorBorde := Yellow;
    Cards[3].ColorValor := White;
    Cards[3].ColorDetalle := LightRed;

    Cards[4].Titulo := 'STOCK BAJO';
    Cards[4].Valor := '4 items';
    Cards[4].Detalle := 'Nivel normal';
    Cards[4].ColorBorde := LightBlue;
    Cards[4].ColorValor := White;
    Cards[4].ColorDetalle := LightCyan;

    MetaPct := 86;
    MargenPct := 61;
    StockPct := 76;

    Barras[1] := 4; Barras[2] := 3; Barras[3] := 4;
    Barras[4] := 5; Barras[5] := 5; Barras[6] := 4; Barras[7] := 3;

    TopProd[1, 1] := 'Coca-Cola 500ml';  TopProd[1, 2] := 'Bebidas';
    TopProd[1, 3] := '210';              TopProd[1, 4] := '$ 315.000';
    TopProd[2, 1] := 'Agua Mineral 500ml'; TopProd[2, 2] := 'Bebidas';
    TopProd[2, 3] := '185';              TopProd[2, 4] := '$ 185.000';
    TopProd[3, 1] := 'Galletitas Oreo';  TopProd[3, 2] := 'Galletas';
    TopProd[3, 3] := '124';              TopProd[3, 4] := '$ 173.600';
  end;

  { --- Periodo 3: MES --- }
  with Datos[3] do
  begin
    Cards[1].Titulo := 'VENTAS MES';
    Cards[1].Valor := '$ 4.120.000';
    Cards[1].Detalle := CH_FLECHA_ARR + ' +16% mes ant';
    Cards[1].ColorBorde := LightCyan;
    Cards[1].ColorValor := White;
    Cards[1].ColorDetalle := LightGreen;

    Cards[2].Titulo := 'TICKETS';
    Cards[2].Valor := '2.310';
    Cards[2].Detalle := CH_FLECHA_ARR + ' +11% mes ant';
    Cards[2].ColorBorde := LightGreen;
    Cards[2].ColorValor := White;
    Cards[2].ColorDetalle := LightGreen;

    Cards[3].Titulo := 'TICKET PROM.';
    Cards[3].Valor := '$ 1.783';
    Cards[3].Detalle := CH_FLECHA_ARR + ' +4% mes ant';
    Cards[3].ColorBorde := Yellow;
    Cards[3].ColorValor := White;
    Cards[3].ColorDetalle := LightCyan;

    Cards[4].Titulo := 'STOCK BAJO';
    Cards[4].Valor := '9 items';
    Cards[4].Detalle := '! Pedir prov.';
    Cards[4].ColorBorde := LightRed;
    Cards[4].ColorValor := Yellow;
    Cards[4].ColorDetalle := LightRed;

    MetaPct := 93;
    MargenPct := 64;
    StockPct := 68;

    Barras[1] := 3; Barras[2] := 5; Barras[3] := 4;
    Barras[4] := 3; Barras[5] := 5; Barras[6] := 5; Barras[7] := 4;

    TopProd[1, 1] := 'Coca-Cola 500ml';  TopProd[1, 2] := 'Bebidas';
    TopProd[1, 3] := '890';              TopProd[1, 4] := '$ 1.335.000';
    TopProd[2, 1] := 'Alfajor Jorgito';  TopProd[2, 2] := 'Golosinas';
    TopProd[2, 3] := '940';              TopProd[2, 4] := '$ 846.000';
    TopProd[3, 1] := 'Chocolate Cofler'; TopProd[3, 2] := 'Golosinas';
    TopProd[3, 3] := '520';              TopProd[3, 4] := '$ 624.000';
  end;
end;

{ ======================== Dibujo ======================== }

procedure DibujarKpiCard(X, Y: Integer; const C: TKpiCard);
var
  AttrAnt: Byte;
begin
  AttrAnt := TextAttr;
  TextBackground(Black);

  GotoXY(X, Y);
  TextColor(C.ColorBorde);
  Write(CH_ESQ_SI, RepetirChar(CH_HORIZ, 16), CH_ESQ_SD);

  GotoXY(X, Y + 1);
  TextColor(C.ColorBorde); Write(CH_VERT, ' ');
  TextColor(LightGray);    Write(RellenarDer(C.Titulo, 14));
  TextColor(C.ColorBorde); Write(' ', CH_VERT);

  GotoXY(X, Y + 2);
  TextColor(C.ColorBorde); Write(CH_VERT, ' ');
  TextColor(C.ColorValor); Write(RellenarDer(C.Valor, 14));
  TextColor(C.ColorBorde); Write(' ', CH_VERT);

  GotoXY(X, Y + 3);
  TextColor(C.ColorBorde);   Write(CH_VERT, ' ');
  TextColor(C.ColorDetalle); Write(RellenarDer(C.Detalle, 14));
  TextColor(C.ColorBorde);   Write(' ', CH_VERT);

  GotoXY(X, Y + 4);
  TextColor(C.ColorBorde);
  Write(CH_ESQ_II, RepetirChar(CH_HORIZ, 16), CH_ESQ_ID);

  TextAttr := AttrAnt;
end;

procedure DibujarGraficoBarras(const D: TDatoPeriodo);
const
  Dias: array[1..7] of string[3] = ('Lun', 'Mar', 'Mie', 'Jue', 'Vie', 'Sab', 'Dom');
var
  AttrAnt: Byte;
  Dia, Nivel, BX, BY, MaxVal: Integer;
begin
  AttrAnt := TextAttr;
  TextBackground(Black);

  { Titulo de seccion y divisor vertical }
  GotoXY(43, 9);
  TextColor(Yellow);
  Write('ACTIVIDAD SEMANAL');

  TextColor(DarkGray);
  for Nivel := 9 to 15 do
  begin
    GotoXY(41, Nivel);
    Write(CH_VERT);
  end;

  MaxVal := 1;
  for Dia := 1 to 7 do
    if D.Barras[Dia] > MaxVal then
      MaxVal := D.Barras[Dia];

  { 5 filas de barras: Y = 10 (nivel 5) hasta Y = 14 (nivel 1) }
  for Nivel := 5 downto 1 do
  begin
    BY := 15 - Nivel;
    for Dia := 1 to 7 do
    begin
      BX := 45 + (Dia - 1) * 5;
      GotoXY(BX, BY);
      if D.Barras[Dia] >= Nivel then
      begin
        if D.Barras[Dia] = MaxVal then
          TextColor(LightGreen)
        else
          TextColor(LightCyan);
        Write(CH_BLOQUE, CH_BLOQUE);
      end
      else
      begin
        TextColor(DarkGray);
        Write('  ');
      end;
    end;
  end;

  { Etiquetas de dias }
  TextColor(LightGray);
  for Dia := 1 to 7 do
  begin
    BX := 45 + (Dia - 1) * 5;
    GotoXY(BX, 15);
    Write(Dias[Dia]);
  end;

  TextAttr := AttrAnt;
end;

procedure ActualizarTabla(const D: TDatoPeriodo);
var
  F: Integer;
begin
  TblTop.LimpiarFilas;
  for F := 1 to 3 do
  begin
    TblTop.AgregarFila;
    TblTop.SetCelda(F, 1, D.TopProd[F, 1]);
    TblTop.SetCelda(F, 2, D.TopProd[F, 2]);
    TblTop.SetCelda(F, 3, RellenarIzq(D.TopProd[F, 3], 9));
    TblTop.SetCelda(F, 4, RellenarIzq(D.TopProd[F, 4], 15));
  end;
  TblTop.SetFilaSeleccionada(1);
end;

procedure DibujarPanel;
var
  I: Integer;
begin
  TextBackground(Black);
  TextColor(LightGray);
  Scr.DibujarMarco;

  { Barra superior de periodo }
  GotoXY(3, 2);
  TextColor(LightGray);
  Write('Periodo:');
  GrpPeriodo.SetSoloActivo(PeriodoActual);
  GrpPeriodo.Dibujar;

  GotoXY(61, 2);
  TextColor(DarkGray);
  Write('[F5] Actualizar');

  { 4 tarjetas KPI }
  for I := 1 to 4 do
    DibujarKpiCard(3 + (I - 1) * 19, 3, Datos[PeriodoActual].Cards[I]);

  { Metricas con TProgress }
  GotoXY(3, 9);
  TextColor(Yellow);
  Write('METRICAS CLAVE');

  PrgMeta.SetValor(Datos[PeriodoActual].MetaPct);
  PrgMeta.Dibujar;

  PrgMargen.SetValor(Datos[PeriodoActual].MargenPct);
  PrgMargen.Dibujar;

  PrgStock.SetValor(Datos[PeriodoActual].StockPct);
  PrgStock.Dibujar;

  { Grafico de barras ASCII }
  DibujarGraficoBarras(Datos[PeriodoActual]);

  { Tabla de top productos }
  ActualizarTabla(Datos[PeriodoActual]);
  TblTop.Dibujar;

  { Pie de ayuda (fila 25 sin tocar col 80) }
  GotoXY(3, 25);
  TextBackground(Black);
  TextColor(DarkGray);
  Write(RellenarDer(
    '[Izq/Der] Periodo   [1/2/3] Seleccion rapida   [F5] Refrescar   [Esc] Salir',
    75));
end;

procedure SimularActualizacion;
var
  Alr: TAlert;
  I, Delta: Integer;
begin
  with Datos[PeriodoActual] do
  begin
    Delta := Random(7) - 3;
    MetaPct := MetaPct + Delta;
    if MetaPct < 10 then MetaPct := 10 else if MetaPct > 100 then MetaPct := 100;

    Delta := Random(7) - 3;
    MargenPct := MargenPct + Delta;
    if MargenPct < 10 then MargenPct := 10 else if MargenPct > 100 then MargenPct := 100;

    Delta := Random(7) - 3;
    StockPct := StockPct + Delta;
    if StockPct < 10 then StockPct := 10 else if StockPct > 100 then StockPct := 100;

    for I := 1 to 7 do
      Barras[I] := Random(5) + 1;
  end;

  DibujarPanel;
  Alr.Init('Metricas actualizadas.', ALR_INFO);
  Alr.Mostrar(1000);
  Alr.Done;
end;

{ ======================== Programa Principal ======================== }

begin
  Randomize;
  TextBackground(Black);
  TextColor(LightGray);
  ClrScr;

  CargarDatosIniciales;

  Scr.Init(1, 1, 80, 24, 'PANEL DE CONTROL - WINDOS');

  GrpPeriodo.Init(12, 2, BG_PRIMARY);
  GrpPeriodo.AgregarBoton('Hoy');
  GrpPeriodo.AgregarBoton('Semana');
  GrpPeriodo.AgregarBoton('Mes');

  PrgMeta.Init(3, 10, 28, 100, PRG_SUCCESS);
  PrgMeta.SetEtiqueta('Meta de ventas:');

  PrgMargen.Init(3, 12, 28, 100, PRG_INFO);
  PrgMargen.SetEtiqueta('Margen operativo:');

  PrgStock.Init(3, 14, 28, 100, PRG_WARNING);
  PrgStock.SetEtiqueta('Nivel de stock:');

  TblTop.Init(3, 17, 3);
  TblTop.SetAncho(75);
  TblTop.AgregarColumna('Producto', 28);
  TblTop.AgregarColumna('Categoria', 16);
  TblTop.AgregarColumna('Cant.', 10);
  TblTop.AgregarColumna('Total', 16);

  PeriodoActual := 1;
  DibujarPanel;

  Salir := False;
  repeat
    Tecla := ReadKey;
    if Tecla = #0 then
    begin
      Tecla := ReadKey;
      case Tecla of
        #75: { Izquierda }
          begin
            if PeriodoActual > 1 then Dec(PeriodoActual) else PeriodoActual := 3;
            DibujarPanel;
          end;
        #77: { Derecha }
          begin
            if PeriodoActual < 3 then Inc(PeriodoActual) else PeriodoActual := 1;
            DibujarPanel;
          end;
        #63: { F5 }
          SimularActualizacion;
      end;
    end
    else
    begin
      case Tecla of
        #27, 'q', 'Q':
          Salir := True;
        '1':
          begin
            PeriodoActual := 1;
            DibujarPanel;
          end;
        '2':
          begin
            PeriodoActual := 2;
            DibujarPanel;
          end;
        '3':
          begin
            PeriodoActual := 3;
            DibujarPanel;
          end;
        'r', 'R':
          SimularActualizacion;
      end;
    end;
  until Salir;

  TblTop.Done;
  PrgStock.Done;
  PrgMargen.Done;
  PrgMeta.Done;
  GrpPeriodo.Done;
  Scr.Done;

  TextBackground(Black);
  TextColor(LightGray);
  ClrScr;
end.
