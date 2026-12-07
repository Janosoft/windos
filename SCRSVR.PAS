program ScrSvr;

uses Crt, Dos;

const
  DVD_ANCHO = 12;
  DVD_ALTO  = 3;

  CH_ESQ_SI = #218;
  CH_HORIZ  = #196;
  CH_ESQ_SD = #191;
  CH_VERT   = #179;
  CH_ESQ_II = #192;
  CH_ESQ_ID = #217;

var
  SegVid: Word;
  AnchoPant, AltoPant: Integer;
  PosX, PosY, OldX, OldY: Integer;
  DX, DY: Integer;
  MaxX, MaxY: Integer;

procedure OcultarCursor;
var
  Regs: Registers;
begin
  Regs.AH := $01;
  Regs.CH := $20;
  Regs.CL := $00;
  Intr($10, Regs);
end;

procedure MostrarCursor;
var
  Regs: Registers;
begin
  Regs.AH := $01;
  Regs.CH := $06;
  Regs.CL := $07;
  Intr($10, Regs);
end;

procedure PonerCelda(X, Y: Integer; Ch: Char; Fondo, Texto: Byte);
var
  Attr: Byte;
  OfsVid: Word;
begin
  Attr := ((Fondo and $07) shl 4) or (Texto and $0F);
  OfsVid := ((Y - 1) * AnchoPant + (X - 1)) * 2;
  MemW[SegVid:OfsVid] := (Word(Attr) shl 8) or Ord(Ch);
end;

procedure DibujarDVD(X, Y: Integer);
const
  LineaMedia: string[10] = '   DVD    ';
var
  I: Integer;
begin
  PonerCelda(X, Y, CH_ESQ_SI, Blue, White);
  for I := 1 to DVD_ANCHO - 2 do
    PonerCelda(X + I, Y, CH_HORIZ, Blue, White);
  PonerCelda(X + DVD_ANCHO - 1, Y, CH_ESQ_SD, Blue, White);

  PonerCelda(X, Y + 1, CH_VERT, Blue, White);
  for I := 1 to DVD_ANCHO - 2 do
    PonerCelda(X + I, Y + 1, LineaMedia[I], Blue, White);
  PonerCelda(X + DVD_ANCHO - 1, Y + 1, CH_VERT, Blue, White);

  PonerCelda(X, Y + 2, CH_ESQ_II, Blue, White);
  for I := 1 to DVD_ANCHO - 2 do
    PonerCelda(X + I, Y + 2, CH_HORIZ, Blue, White);
  PonerCelda(X + DVD_ANCHO - 1, Y + 2, CH_ESQ_ID, Blue, White);
end;

procedure BorrarRastro(OX, OY, NX, NY: Integer);
var
  I, J: Integer;
begin
  for J := OY to OY + DVD_ALTO - 1 do
    for I := OX to OX + DVD_ANCHO - 1 do
      if (I < NX) or (I >= NX + DVD_ANCHO) or
         (J < NY) or (J >= NY + DVD_ALTO) then
        PonerCelda(I, J, ' ', Black, Black);
end;

begin
  Randomize;
  if LastMode = Mono then SegVid := $B000 else SegVid := $B800;
  AnchoPant := Lo(WindMax) + 1;
  AltoPant := Hi(WindMax) + 1;

  TextBackground(Black);
  TextColor(LightGray);
  ClrScr;
  OcultarCursor;

  MaxX := AnchoPant - DVD_ANCHO + 1;
  MaxY := AltoPant - DVD_ALTO + 1;

  PosX := Random(MaxX) + 1;
  PosY := Random(MaxY) + 1;
  if Random(2) = 0 then DX := 1 else DX := -1;
  if Random(2) = 0 then DY := 1 else DY := -1;

  DibujarDVD(PosX, PosY);

  while not KeyPressed do
  begin
    Delay(80);

    OldX := PosX;
    OldY := PosY;
    PosX := PosX + DX;
    PosY := PosY + DY;

    if PosX <= 1 then
    begin
      PosX := 1;
      DX := 1;
    end
    else if PosX >= MaxX then
    begin
      PosX := MaxX;
      DX := -1;
    end;

    if PosY <= 1 then
    begin
      PosY := 1;
      DY := 1;
    end
    else if PosY >= MaxY then
    begin
      PosY := MaxY;
      DY := -1;
    end;

    DibujarDVD(PosX, PosY);
    BorrarRastro(OldX, OldY, PosX, PosY);
  end;

  if ReadKey = #0 then ReadKey;
  MostrarCursor;
  TextBackground(Black);
  TextColor(LightGray);
  ClrScr;
end.
