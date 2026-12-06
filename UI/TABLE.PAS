unit Table;

interface

uses Crt;

const
  MAX_COLS_TBL  = 8;
  MAX_FILAS_TBL = 30;
  MAX_VIS_TBL   = 6;

  { Bordes simples (iguales en CP437 y CP850) }
  TBL_VERT  = #179; { │ }
  TBL_DERT  = #180; { ┤ }
  TBL_ESQSD = #191; { ┐ }
  TBL_ESQII = #192; { └ }
  TBL_ARRT  = #193; { ┴ }
  TBL_ABAT  = #194; { ┬ }
  TBL_IZQT  = #195; { ├ }
  TBL_HORIZ = #196; { ─ }
  TBL_CRUZ  = #197; { ┼ }
  TBL_ESQID = #217; { ┘ }
  TBL_ESQSI = #218; { ┌ }

type
  TColumnaTbl = record
    Titulo: string[24];
    Ancho: Integer;
  end;

  TTable = object
    X, Y: Integer;
    Columnas: array[1..MAX_COLS_TBL] of TColumnaTbl;
    CantCols: Integer;
    Celdas: array[1..MAX_FILAS_TBL, 1..MAX_COLS_TBL] of string[30];
    CantFilas: Integer;
    FilasVisibles: Integer;
    FilaSel: Integer;
    TopFila: Integer;
    AnchoObjetivo: Integer;
    Enfocado: Boolean;
    ColorBorde: Byte;
    ColorCabFondo: Byte;
    ColorCabTexto: Byte;
    ColorFondo: Byte;
    ColorTexto: Byte;
    ColorSelFondo: Byte;
    ColorSelTexto: Byte;

    constructor Init(AX, AY, AFilasVisibles: Integer);
    destructor Done; virtual;
    procedure AgregarColumna(ATitulo: string; AAncho: Integer);
    function AgregarFila: Integer;
    procedure LimpiarFilas;
    procedure SetCelda(Fila, Col: Integer; AValor: string);
    function GetCelda(Fila, Col: Integer): string;
    function GetFilaSeleccionada: Integer;
    procedure SetFilaSeleccionada(AFila: Integer);
    procedure SetAncho(AAncho: Integer);
    procedure SetColores(ABorde, ACabFondo, ACabTexto, AFondo, ATexto,
      ASelFondo, ASelTexto: Byte);
    procedure Dibujar; virtual;
    function Ejecutar: Integer; virtual;
  end;

implementation

function MaxInt(A, B: Integer): Integer;
begin
  if A > B then MaxInt := A else MaxInt := B;
end;

function MinInt(A, B: Integer): Integer;
begin
  if A < B then MinInt := A else MinInt := B;
end;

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

{ ======================== TTable ======================== }

constructor TTable.Init(AX, AY, AFilasVisibles: Integer);
begin
  X := AX;
  Y := AY;
  FilasVisibles := MaxInt(1, MinInt(AFilasVisibles, MAX_FILAS_TBL));
  CantCols := 0;
  CantFilas := 0;
  FilaSel := 1;
  TopFila := 1;
  AnchoObjetivo := -1; { -1 = usar ancho de columnas; 0 = todo el ancho }
  Enfocado := False;

  ColorBorde := LightGray;
  ColorCabFondo := Blue;
  ColorCabTexto := Yellow;
  ColorFondo := Black;
  ColorTexto := LightGray;
  ColorSelFondo := Cyan;
  ColorSelTexto := Black;
end;

destructor TTable.Done;
begin
end;

procedure TTable.AgregarColumna(ATitulo: string; AAncho: Integer);
begin
  if CantCols < MAX_COLS_TBL then
  begin
    Inc(CantCols);
    Columnas[CantCols].Titulo := ATitulo;
    Columnas[CantCols].Ancho := MaxInt(3, AAncho);
  end;
end;

function TTable.AgregarFila: Integer;
var
  C: Integer;
begin
  if CantFilas < MAX_FILAS_TBL then
  begin
    Inc(CantFilas);
    for C := 1 to MAX_COLS_TBL do
      Celdas[CantFilas, C] := '';
    AgregarFila := CantFilas;
  end
  else
    AgregarFila := 0;
end;

procedure TTable.LimpiarFilas;
begin
  CantFilas := 0;
  FilaSel := 1;
  TopFila := 1;
end;

procedure TTable.SetCelda(Fila, Col: Integer; AValor: string);
begin
  if (Fila >= 1) and (Fila <= CantFilas) and
     (Col >= 1) and (Col <= CantCols) then
    Celdas[Fila, Col] := AValor;
end;

function TTable.GetCelda(Fila, Col: Integer): string;
begin
  if (Fila >= 1) and (Fila <= CantFilas) and
     (Col >= 1) and (Col <= CantCols) then
    GetCelda := Celdas[Fila, Col]
  else
    GetCelda := '';
end;

function TTable.GetFilaSeleccionada: Integer;
begin
  if (CantFilas > 0) and (FilaSel >= 1) and (FilaSel <= CantFilas) then
    GetFilaSeleccionada := FilaSel
  else
    GetFilaSeleccionada := 0;
end;

procedure TTable.SetFilaSeleccionada(AFila: Integer);
begin
  if (AFila >= 1) and (AFila <= CantFilas) then
    FilaSel := AFila;
end;

procedure TTable.SetAncho(AAncho: Integer);
begin
  AnchoObjetivo := AAncho;
end;

procedure TTable.SetColores(ABorde, ACabFondo, ACabTexto, AFondo, ATexto,
  ASelFondo, ASelTexto: Byte);
begin
  ColorBorde := ABorde;
  ColorCabFondo := ACabFondo;
  ColorCabTexto := ACabTexto;
  ColorFondo := AFondo;
  ColorTexto := ATexto;
  ColorSelFondo := ASelFondo;
  ColorSelTexto := ASelTexto;
end;

procedure TTable.Dibujar;
var
  AttrAnt: Byte;
  C, F, CurY, FilaReal: Integer;
  AnchoCols: array[1..MAX_COLS_TBL] of Integer;
  SumaActual, AnchoMeta, Extra, PorCol, Resto: Integer;
begin
  if CantCols = 0 then Exit;
  AttrAnt := TextAttr;

  SumaActual := CantCols + 1; { bordes verticales }
  for C := 1 to CantCols do
  begin
    AnchoCols[C] := Columnas[C].Ancho;
    SumaActual := SumaActual + AnchoCols[C];
  end;

  if AnchoObjetivo = 0 then
    AnchoMeta := (Lo(WindMax) + 1) - X + 1
  else if AnchoObjetivo > 0 then
    AnchoMeta := AnchoObjetivo
  else
    AnchoMeta := SumaActual;

  if AnchoMeta > SumaActual then
  begin
    Extra := AnchoMeta - SumaActual;
    PorCol := Extra div CantCols;
    Resto := Extra mod CantCols;
    for C := 1 to CantCols do
      AnchoCols[C] := AnchoCols[C] + PorCol;
    AnchoCols[CantCols] := AnchoCols[CantCols] + Resto;
  end;

  if FilaSel < TopFila then
    TopFila := FilaSel;
  if FilaSel >= TopFila + FilasVisibles then
    TopFila := FilaSel - FilasVisibles + 1;

  { 1. Borde superior: ┌───┬───┐ }
  GotoXY(X, Y);
  TextBackground(ColorFondo);
  TextColor(ColorBorde);
  Write(TBL_ESQSI);
  for C := 1 to CantCols do
  begin
    Write(RepetirChar(TBL_HORIZ, AnchoCols[C]));
    if C < CantCols then Write(TBL_ABAT) else Write(TBL_ESQSD);
  end;

  { 2. Cabecera: │Col1│Col2│ }
  GotoXY(X, Y + 1);
  TextBackground(ColorFondo);
  TextColor(ColorBorde);
  Write(TBL_VERT);
  for C := 1 to CantCols do
  begin
    TextBackground(ColorCabFondo);
    TextColor(ColorCabTexto);
    Write(RellenarDer(Columnas[C].Titulo, AnchoCols[C]));
    TextBackground(ColorFondo);
    TextColor(ColorBorde);
    Write(TBL_VERT);
  end;

  { 3. Separador cabecera: ├───┼───┤ }
  GotoXY(X, Y + 2);
  TextBackground(ColorFondo);
  TextColor(ColorBorde);
  Write(TBL_IZQT);
  for C := 1 to CantCols do
  begin
    Write(RepetirChar(TBL_HORIZ, AnchoCols[C]));
    if C < CantCols then Write(TBL_CRUZ) else Write(TBL_DERT);
  end;

  { 4. Filas de datos }
  CurY := Y + 3;
  for F := 0 to FilasVisibles - 1 do
  begin
    FilaReal := TopFila + F;
    GotoXY(X, CurY + F);
    TextBackground(ColorFondo);
    TextColor(ColorBorde);
    Write(TBL_VERT);

    for C := 1 to CantCols do
    begin
      if (FilaReal <= CantFilas) and (FilaReal = FilaSel) then
      begin
        if Enfocado then
        begin
          TextBackground(ColorSelFondo);
          TextColor(ColorSelTexto);
        end
        else
        begin
          TextBackground(Blue);
          TextColor(White);
        end;
      end
      else
      begin
        TextBackground(ColorFondo);
        TextColor(ColorTexto);
      end;

      if FilaReal <= CantFilas then
        Write(RellenarDer(Celdas[FilaReal, C], AnchoCols[C]))
      else
        Write(RepetirChar(' ', AnchoCols[C]));

      TextBackground(ColorFondo);
      TextColor(ColorBorde);
      Write(TBL_VERT);
    end;
  end;

  { 5. Borde inferior: └───┴───┘ }
  GotoXY(X, CurY + FilasVisibles);
  TextBackground(ColorFondo);
  TextColor(ColorBorde);
  Write(TBL_ESQII);
  for C := 1 to CantCols do
  begin
    Write(RepetirChar(TBL_HORIZ, AnchoCols[C]));
    if C < CantCols then Write(TBL_ARRT) else Write(TBL_ESQID);
  end;

  TextAttr := AttrAnt;
end;

function TTable.Ejecutar: Integer;
var
  Tecla: Char;
  Terminado, Confirmado: Boolean;
begin
  if (CantCols = 0) or (CantFilas = 0) then
  begin
    Ejecutar := 0;
    Exit;
  end;

  Enfocado := True;
  Terminado := False;
  Confirmado := False;

  repeat
    Dibujar;

    Tecla := ReadKey;
    if Tecla = #0 then
    begin
      Tecla := ReadKey;
      case Tecla of
        #72: { Arriba }
          if FilaSel > 1 then Dec(FilaSel);
        #80: { Abajo }
          if FilaSel < CantFilas then Inc(FilaSel);
        #71: { Home }
          FilaSel := 1;
        #79: { End }
          FilaSel := CantFilas;
        #73: { PgUp }
          FilaSel := MaxInt(1, FilaSel - FilasVisibles);
        #81: { PgDn }
          FilaSel := MinInt(CantFilas, FilaSel + FilasVisibles);
      end;
    end
    else
    begin
      case Tecla of
        #13, #32: { Enter o Espacio }
          begin
            Terminado := True;
            Confirmado := True;
          end;
        #27: { Esc }
          begin
            Terminado := True;
            Confirmado := False;
          end;
      end;
    end;
  until Terminado;

  Enfocado := False;
  Dibujar;

  if Confirmado then
    Ejecutar := FilaSel
  else
    Ejecutar := 0;
end;

end.
