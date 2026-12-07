program Calc;

uses Crt, Screen, Field, Button, Alert;

const
  FILAS_BTN = 5;
  COLS_BTN  = 4;
  ANCHO_DSP = 29;

var
  Scr: TScreen;
  FldDisplay: TField;
  Botones: array[1..FILAS_BTN, 1..COLS_BTN] of TButton;

  Entrada: string[24];
  Acumulador: Real;
  Operador: Char;
  NuevoNumero: Boolean;
  FocoFila, FocoCol: Integer;
  ModoFlechas: Boolean;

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

function RellenarIzq(S: string; Ancho: Integer): string;
begin
  if Length(S) >= Ancho then
    RellenarIzq := Copy(S, Length(S) - Ancho + 1, Ancho)
  else
    RellenarIzq := RepetirChar(' ', Ancho - Length(S)) + S;
end;

function FormatearNumero(V: Real): string;
var
  S: string;
  I: Integer;
begin
  if Abs(V) < 1E-9 then V := 0.0;
  if Abs(V) >= 1E12 then
  begin
    Str(V:0:2, S);
    FormatearNumero := S;
    Exit;
  end;
  Str(V:0:6, S);
  if Pos('.', S) > 0 then
  begin
    I := Length(S);
    while (I > 1) and (S[I] = '0') do
      Dec(I);
    if S[I] = '.' then
      Dec(I);
    S := Copy(S, 1, I);
  end;
  FormatearNumero := S;
end;

procedure MostrarAlerta(Mensaje: string; Variante: Byte);
var
  Alr: TAlert;
begin
  Alr.Init(Mensaje, Variante);
  Alr.Mostrar(1600);
  Alr.Done;
end;

{ ======================== Dibujo ======================== }

procedure DibujarExpresion;
var
  AttrAnt: Byte;
  Txt: string;
begin
  AttrAnt := TextAttr;
  if Operador <> ' ' then
    Txt := FormatearNumero(Acumulador) + ' ' + Operador
  else
    Txt := '';

  GotoXY(Scr.X + 3, Scr.Y + 1);
  TextBackground(Scr.ColorFondo);
  TextColor(LightGray);
  Write(RellenarIzq(Txt, ANCHO_DSP + 2));
  TextAttr := AttrAnt;
end;

procedure DibujarDisplay;
begin
  DibujarExpresion;
  FldDisplay.SetValor(RellenarIzq(Entrada, ANCHO_DSP));
  FldDisplay.Dibujar;
end;

procedure DibujarBotones;
var
  F, C: Integer;
begin
  for F := 1 to FILAS_BTN do
    for C := 1 to COLS_BTN do
    begin
      Botones[F, C].SetEnfocado((F = FocoFila) and (C = FocoCol));
      Botones[F, C].Dibujar;
    end;
end;

procedure DibujarAyuda;
var
  AttrAnt: Byte;
begin
  AttrAnt := TextAttr;
  GotoXY(Scr.X + 4, Scr.Y + 14);
  TextBackground(Scr.ColorFondo);
  TextColor(DarkGray);
  Write('Teclado o Flechas  [Esc] Salir');
  TextAttr := AttrAnt;
end;

procedure DibujarTodo;
begin
  Scr.DibujarMarco;
  DibujarDisplay;
  DibujarBotones;
  DibujarAyuda;
end;

procedure MoverFoco(NuevaFila, NuevaCol: Integer);
begin
  Botones[FocoFila, FocoCol].SetEnfocado(False);
  Botones[FocoFila, FocoCol].Dibujar;
  FocoFila := NuevaFila;
  FocoCol := NuevaCol;
  Botones[FocoFila, FocoCol].SetEnfocado(True);
  Botones[FocoFila, FocoCol].Dibujar;
end;

{ ======================== Logica ======================== }

procedure LimpiarTodo;
begin
  Entrada := '0';
  Acumulador := 0.0;
  Operador := ' ';
  NuevoNumero := True;
end;

procedure LimpiarEntrada;
begin
  Entrada := '0';
  NuevoNumero := True;
end;

procedure IngresarDigito(D: Char);
begin
  if NuevoNumero then
  begin
    Entrada := D;
    NuevoNumero := False;
  end
  else if Entrada = '0' then
    Entrada := D
  else if Length(Entrada) < 16 then
    Entrada := Entrada + D;
end;

procedure IngresarPunto;
begin
  if NuevoNumero then
  begin
    Entrada := '0.';
    NuevoNumero := False;
  end
  else if (Pos('.', Entrada) = 0) and (Length(Entrada) < 16) then
    Entrada := Entrada + '.';
end;

procedure BorrarUltimo;
begin
  if NuevoNumero then Exit;
  if Length(Entrada) <= 1 then
  begin
    Entrada := '0';
    NuevoNumero := True;
  end
  else
  begin
    Delete(Entrada, Length(Entrada), 1);
    if (Entrada = '-') or (Entrada = '') then
    begin
      Entrada := '0';
      NuevoNumero := True;
    end;
  end;
end;

procedure CambiarSigno;
var
  V: Real;
  Err: Integer;
begin
  Val(Entrada, V, Err);
  if (Err = 0) and (V <> 0.0) then
    Entrada := FormatearNumero(-V);
end;

function CalcularOperacion(A, B: Real; Op: Char; var Res: Real): Boolean;
begin
  CalcularOperacion := True;
  case Op of
    '+': Res := A + B;
    '-': Res := A - B;
    '*': Res := A * B;
    '/':
      if Abs(B) < 1E-12 then
      begin
        CalcularOperacion := False;
        MostrarAlerta('Error: no se puede dividir por cero.', ALR_DANGER);
      end
      else
        Res := A / B;
  else
    Res := B;
  end;
end;

procedure AplicarOperador(NuevoOp: Char);
var
  Actual, Res: Real;
  Err: Integer;
begin
  Val(Entrada, Actual, Err);
  if Err <> 0 then Actual := 0.0;

  if (Operador <> ' ') and (not NuevoNumero) then
  begin
    if not CalcularOperacion(Acumulador, Actual, Operador, Res) then
    begin
      LimpiarTodo;
      Exit;
    end;
    Acumulador := Res;
    Entrada := FormatearNumero(Res);
  end
  else
    Acumulador := Actual;

  Operador := NuevoOp;
  NuevoNumero := True;
end;

procedure EjecutarIgual;
var
  Actual, Res: Real;
  Err: Integer;
begin
  if Operador = ' ' then Exit;

  Val(Entrada, Actual, Err);
  if Err <> 0 then Actual := 0.0;

  if not CalcularOperacion(Acumulador, Actual, Operador, Res) then
  begin
    LimpiarTodo;
    Exit;
  end;

  Entrada := FormatearNumero(Res);
  Acumulador := Res;
  Operador := ' ';
  NuevoNumero := True;
end;

procedure EjecutarBoton(F, C: Integer);
var
  Txt: string;
begin
  Txt := Botones[F, C].Texto;
  if Txt = 'C' then LimpiarTodo
  else if Txt = 'CE' then LimpiarEntrada
  else if Txt = '<-' then BorrarUltimo
  else if Txt = '+/-' then CambiarSigno
  else if Txt = '.' then IngresarPunto
  else if Txt = '=' then EjecutarIgual
  else if (Txt = '+') or (Txt = '-') or (Txt = '*') or (Txt = '/') then
    AplicarOperador(Txt[1])
  else if (Length(Txt) = 1) and (Txt[1] >= '0') and (Txt[1] <= '9') then
    IngresarDigito(Txt[1]);

  DibujarDisplay;
end;

procedure InicializarBotones;
const
  Etiquetas: array[1..FILAS_BTN, 1..COLS_BTN] of string[3] = (
    ('C',   'CE', '<-', '/'),
    ('7',   '8',  '9',  '*'),
    ('4',   '5',  '6',  '-'),
    ('1',   '2',  '3',  '+'),
    ('+/-', '0',  '.',  '=')
  );
  Variantes: array[1..FILAS_BTN, 1..COLS_BTN] of Byte = (
    (BTN_DANGER,    BTN_WARNING, BTN_SECONDARY, BTN_INFO),
    (BTN_PRIMARY,   BTN_PRIMARY, BTN_PRIMARY,   BTN_INFO),
    (BTN_PRIMARY,   BTN_PRIMARY, BTN_PRIMARY,   BTN_INFO),
    (BTN_PRIMARY,   BTN_PRIMARY, BTN_PRIMARY,   BTN_INFO),
    (BTN_SECONDARY, BTN_PRIMARY, BTN_SECONDARY, BTN_SUCCESS)
  );
var
  F, C, BX, BY: Integer;
begin
  for F := 1 to FILAS_BTN do
  begin
    BY := Scr.Y + 4 + (F - 1) * 2;
    for C := 1 to COLS_BTN do
    begin
      BX := Scr.X + 3 + (C - 1) * 8;
      Botones[F, C].Init(BX, BY, Etiquetas[F, C], Variantes[F, C]);
      Botones[F, C].SetAnchoMin(7);
    end;
  end;
end;

function BuscarBotonPorTecla(Ch: Char; var F, C: Integer): Boolean;
var
  I, J: Integer;
  Objetivo: string[3];
begin
  BuscarBotonPorTecla := False;
  case Ch of
    '0'..'9', '.', '+', '-', '*', '/', '=': Objetivo := Ch;
    'c', 'C': Objetivo := 'C';
    #8: Objetivo := '<-';
  else
    Exit;
  end;

  for I := 1 to FILAS_BTN do
    for J := 1 to COLS_BTN do
      if Botones[I, J].Texto = Objetivo then
      begin
        F := I;
        C := J;
        BuscarBotonPorTecla := True;
        Exit;
      end;
end;

{ ======================== Programa Principal ======================== }

var
  Tecla: Char;
  Salir: Boolean;
  BF, BC, NF, NC: Integer;

begin
  TextBackground(Black);
  TextColor(LightGray);
  ClrScr;

  Scr.InitCentrado('CALCULADORA', 37, 16);

  FldDisplay.Init(Scr.X + 3, Scr.Y + 2, ANCHO_DSP, '');
  FldDisplay.SetMaxLen(ANCHO_DSP);
  FldDisplay.SetColores(Black, LightGreen, Black, LightGreen);

  InicializarBotones;
  LimpiarTodo;

  FocoFila := 5;
  FocoCol := 4; { = }
  ModoFlechas := False;

  DibujarTodo;

  Salir := False;
  repeat
    Tecla := ReadKey;
    if Tecla = #0 then
    begin
      Tecla := ReadKey;
      NF := FocoFila;
      NC := FocoCol;
      case Tecla of
        #72: { Arriba }
          if NF > 1 then Dec(NF) else NF := FILAS_BTN;
        #80: { Abajo }
          if NF < FILAS_BTN then Inc(NF) else NF := 1;
        #75: { Izquierda }
          if NC > 1 then Dec(NC) else NC := COLS_BTN;
        #77: { Derecha }
          if NC < COLS_BTN then Inc(NC) else NC := 1;
        #83: { Delete -> CE }
          begin
            ModoFlechas := False;
            MoverFoco(1, 2);
            EjecutarBoton(1, 2);
          end;
      end;
      if (NF <> FocoFila) or (NC <> FocoCol) then
      begin
        ModoFlechas := True;
        MoverFoco(NF, NC);
      end;
    end
    else
    begin
      case Tecla of
        #27: { Esc }
          Salir := True;
        #32: { Espacio: accionar boton enfocado }
          EjecutarBoton(FocoFila, FocoCol);
        #13: { Enter: si navego con flechas acciona boton, sino calcula (=) }
          if ModoFlechas then
            EjecutarBoton(FocoFila, FocoCol)
          else
          begin
            MoverFoco(5, 4);
            EjecutarBoton(5, 4);
          end;
      else
        if BuscarBotonPorTecla(Tecla, BF, BC) then
        begin
          ModoFlechas := False;
          MoverFoco(BF, BC);
          EjecutarBoton(BF, BC);
        end;
      end;
    end;
  until Salir;

  for BF := 1 to FILAS_BTN do
    for BC := 1 to COLS_BTN do
      Botones[BF, BC].Done;
  FldDisplay.Done;
  Scr.Done;

  TextBackground(Black);
  TextColor(LightGray);
  ClrScr;
end.
