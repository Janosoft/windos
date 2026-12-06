unit Select;

interface

uses Crt;

const
  MAX_OPCIONES  = 25;
  MAX_VISIBLES  = 6;

  { Estados estilo Bootstrap }
  SEL_EST_NORMAL   = 0;
  SEL_EST_VALIDO   = 1;
  SEL_EST_INVALIDO = 2;

  { Bordes simples (iguales en CP437 y CP850) }
  SEL_VERT   = #179;
  SEL_ESQ_SD = #191;
  SEL_ESQ_II = #192;
  SEL_HORIZ  = #196;
  SEL_ESQ_ID = #217;
  SEL_ESQ_SI = #218;

type
  PSelect = ^TSelect;
  TSelect = object
    X, Y: Integer;
    Ancho: Integer;
    Etiqueta: string[40];
    Placeholder: string[60];
    Opciones: array[1..MAX_OPCIONES] of string[60];
    CantOpciones: Integer;
    Indice: Integer;
    Estado: Byte;
    Habilitado: Boolean;
    Enfocado: Boolean;
    ColorFondo: Byte;
    ColorTexto: Byte;
    ColorFocoFondo: Byte;
    ColorFocoTexto: Byte;
    ColorListaFondo: Byte;
    ColorListaTexto: Byte;
    ColorItemSelFondo: Byte;
    ColorItemSelTexto: Byte;
    ColorPlaceholder: Byte;
    ColorDesFondo: Byte;
    ColorDesTexto: Byte;
    ColorEtiqueta: Byte;

    constructor Init(AX, AY, AAncho: Integer; AEtiqueta: string);
    destructor Done; virtual;
    procedure AgregarOpcion(AOpcion: string);
    procedure LimpiarOpciones;
    procedure SetIndice(AIndice: Integer);
    function GetIndice: Integer;
    function GetValor: string;
    procedure SetPlaceholder(ATexto: string);
    procedure SetEstado(AEstado: Byte);
    procedure SetHabilitado(AHabilitado: Boolean);
    procedure SetColores(AFondo, ATexto, AFocoFondo, AFocoTexto: Byte);
    function FilaInput: Integer;
    function Validar: Boolean; virtual;
    procedure Dibujar; virtual;
    function Editar: Boolean; virtual;
  end;

implementation

type
  TPantallaBuf = array[0..1999] of Word;
  PPantallaBuf = ^TPantallaBuf;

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

function GuardarRectangulo(X, Y, Ancho, Alto: Integer): PPantallaBuf;
var
  Buf: PPantallaBuf;
  SegVid, OfsVid: Word;
  AnchoPant, Fila, Col, Idx, Cant: Integer;
begin
  Cant := Ancho * Alto;
  if (Cant <= 0) or (Cant > 2000) then
  begin
    GuardarRectangulo := nil;
    Exit;
  end;
  GetMem(Buf, Cant * SizeOf(Word));
  if LastMode = Mono then SegVid := $B000 else SegVid := $B800;
  AnchoPant := Lo(WindMax) + 1;
  Idx := 0;
  for Fila := 0 to Alto - 1 do
    for Col := 0 to Ancho - 1 do
    begin
      OfsVid := ((Y - 1 + Fila) * AnchoPant + (X - 1 + Col)) * 2;
      Buf^[Idx] := MemW[SegVid:OfsVid];
      Inc(Idx);
    end;
  GuardarRectangulo := Buf;
end;

procedure RestaurarRectangulo(X, Y, Ancho, Alto: Integer;
  var Buf: PPantallaBuf);
var
  SegVid, OfsVid: Word;
  AnchoPant, Fila, Col, Idx: Integer;
begin
  if Buf = nil then Exit;
  if LastMode = Mono then SegVid := $B000 else SegVid := $B800;
  AnchoPant := Lo(WindMax) + 1;
  Idx := 0;
  for Fila := 0 to Alto - 1 do
    for Col := 0 to Ancho - 1 do
    begin
      OfsVid := ((Y - 1 + Fila) * AnchoPant + (X - 1 + Col)) * 2;
      MemW[SegVid:OfsVid] := Buf^[Idx];
      Inc(Idx);
    end;
  FreeMem(Buf, Ancho * Alto * SizeOf(Word));
  Buf := nil;
end;

{ ======================== TSelect ======================== }

constructor TSelect.Init(AX, AY, AAncho: Integer; AEtiqueta: string);
begin
  X := AX;
  Y := AY;
  Ancho := MaxInt(6, AAncho);
  Etiqueta := AEtiqueta;
  Placeholder := 'Seleccione...';
  CantOpciones := 0;
  Indice := 0;
  Estado := SEL_EST_NORMAL;
  Habilitado := True;
  Enfocado := False;

  ColorFondo := Blue;
  ColorTexto := White;
  ColorFocoFondo := Cyan;
  ColorFocoTexto := Black;
  ColorListaFondo := Blue;
  ColorListaTexto := LightGray;
  ColorItemSelFondo := Cyan;
  ColorItemSelTexto := White;
  ColorPlaceholder := LightGray;
  ColorDesFondo := LightGray;
  ColorDesTexto := DarkGray;
  ColorEtiqueta := LightGray;
end;

destructor TSelect.Done;
begin
end;

procedure TSelect.AgregarOpcion(AOpcion: string);
begin
  if CantOpciones < MAX_OPCIONES then
  begin
    Inc(CantOpciones);
    Opciones[CantOpciones] := AOpcion;
  end;
end;

procedure TSelect.LimpiarOpciones;
begin
  CantOpciones := 0;
  Indice := 0;
end;

procedure TSelect.SetIndice(AIndice: Integer);
begin
  if (AIndice >= 0) and (AIndice <= CantOpciones) then
    Indice := AIndice;
end;

function TSelect.GetIndice: Integer;
begin
  GetIndice := Indice;
end;

function TSelect.GetValor: string;
begin
  if (Indice >= 1) and (Indice <= CantOpciones) then
    GetValor := Opciones[Indice]
  else
    GetValor := '';
end;

procedure TSelect.SetPlaceholder(ATexto: string);
begin
  Placeholder := ATexto;
end;

procedure TSelect.SetEstado(AEstado: Byte);
begin
  if (AEstado >= SEL_EST_NORMAL) and (AEstado <= SEL_EST_INVALIDO) then
    Estado := AEstado;
end;

procedure TSelect.SetHabilitado(AHabilitado: Boolean);
begin
  Habilitado := AHabilitado;
  if not Habilitado then
    Enfocado := False;
end;

procedure TSelect.SetColores(AFondo, ATexto, AFocoFondo, AFocoTexto: Byte);
begin
  ColorFondo := AFondo;
  ColorTexto := ATexto;
  ColorFocoFondo := AFocoFondo;
  ColorFocoTexto := AFocoTexto;
end;

function TSelect.FilaInput: Integer;
begin
  if Etiqueta <> '' then
    FilaInput := Y + 1
  else
    FilaInput := Y;
end;

function TSelect.Validar: Boolean;
var
  Ok: Boolean;
begin
  Ok := (Indice >= 1) and (Indice <= CantOpciones);
  if Ok then
    Estado := SEL_EST_VALIDO
  else
    Estado := SEL_EST_INVALIDO;
  Dibujar;
  Validar := Ok;
end;

procedure TSelect.Dibujar;
var
  AttrAnt: Byte;
  YIn, AnchoTexto: Integer;
  TextoMostrar: string;
  UsarPlaceholder: Boolean;
begin
  AttrAnt := TextAttr;

  if Etiqueta <> '' then
  begin
    GotoXY(X, Y);
    if not Habilitado then
      TextColor(ColorDesTexto)
    else if Estado = SEL_EST_VALIDO then
      TextColor(LightGreen)
    else if Estado = SEL_EST_INVALIDO then
      TextColor(LightRed)
    else
      TextColor(ColorEtiqueta);
    Write(Etiqueta);
  end;

  YIn := FilaInput;
  AnchoTexto := Ancho;
  UsarPlaceholder := (Indice = 0);

  if UsarPlaceholder then
    TextoMostrar := RellenarDer(Placeholder, AnchoTexto)
  else
    TextoMostrar := RellenarDer(Opciones[Indice], AnchoTexto);

  GotoXY(X, YIn);
  if not Habilitado then
  begin
    TextBackground(ColorDesFondo);
    TextColor(ColorDesTexto);
  end
  else if Enfocado then
  begin
    TextBackground(ColorFocoFondo);
    TextColor(ColorFocoTexto);
  end
  else if Estado = SEL_EST_VALIDO then
  begin
    TextBackground(Green);
    TextColor(White);
  end
  else if Estado = SEL_EST_INVALIDO then
  begin
    TextBackground(Red);
    TextColor(White);
  end
  else
  begin
    TextBackground(ColorFondo);
    if UsarPlaceholder then
      TextColor(ColorPlaceholder)
    else
      TextColor(ColorTexto);
  end;

  Write('[', TextoMostrar, ']');
  TextAttr := AttrAnt;
end;

function TSelect.Editar: Boolean;
var
  AttrAnt: Byte;
  YIn, YLista, AltoLista, AnchoLista, Visibles: Integer;
  AltoPant, TopIdx, SelTemp, I: Integer;
  Buf: PPantallaBuf;
  Tecla: Char;
  Terminado, Confirmado: Boolean;
begin
  if (not Habilitado) or (CantOpciones = 0) then
  begin
    Editar := False;
    Exit;
  end;

  AttrAnt := TextAttr;
  Enfocado := True;
  Dibujar;

  YIn := FilaInput;
  AltoPant := Hi(WindMax) + 1;
  Visibles := MinInt(CantOpciones, MAX_VISIBLES);
  AltoLista := Visibles + 2;
  AnchoLista := Ancho + 2;

  { Abrir hacia abajo si entra, sino hacia arriba }
  if YIn + AltoLista <= AltoPant then
    YLista := YIn + 1
  else
    YLista := MaxInt(1, YIn - AltoLista);

  Buf := GuardarRectangulo(X, YLista, AnchoLista, AltoLista);

  if Indice >= 1 then
    SelTemp := Indice
  else
    SelTemp := 1;
  TopIdx := 1;
  Terminado := False;
  Confirmado := False;

  repeat
    if SelTemp < TopIdx then
      TopIdx := SelTemp;
    if SelTemp >= TopIdx + Visibles then
      TopIdx := SelTemp - Visibles + 1;

    { Borde superior lista }
    GotoXY(X, YLista);
    TextBackground(ColorListaFondo);
    TextColor(White);
    Write(SEL_ESQ_SI, RepetirChar(SEL_HORIZ, AnchoLista - 2), SEL_ESQ_SD);

    { Opciones visibles }
    for I := 0 to Visibles - 1 do
    begin
      GotoXY(X, YLista + 1 + I);
      TextBackground(ColorListaFondo);
      TextColor(White);
      Write(SEL_VERT);

      if TopIdx + I = SelTemp then
      begin
        TextBackground(ColorItemSelFondo);
        TextColor(ColorItemSelTexto);
      end
      else
      begin
        TextBackground(ColorListaFondo);
        TextColor(ColorListaTexto);
      end;
      Write(RellenarDer(Opciones[TopIdx + I], AnchoLista - 2));

      TextBackground(ColorListaFondo);
      TextColor(White);
      Write(SEL_VERT);
    end;

    { Borde inferior lista }
    GotoXY(X, YLista + AltoLista - 1);
    TextBackground(ColorListaFondo);
    TextColor(White);
    Write(SEL_ESQ_II, RepetirChar(SEL_HORIZ, AnchoLista - 2), SEL_ESQ_ID);

    Tecla := ReadKey;
    if Tecla = #0 then
    begin
      Tecla := ReadKey;
      case Tecla of
        #72: { Arriba }
          if SelTemp > 1 then Dec(SelTemp);
        #80: { Abajo }
          if SelTemp < CantOpciones then Inc(SelTemp);
        #71: { Home }
          SelTemp := 1;
        #79: { End }
          SelTemp := CantOpciones;
      end;
    end
    else
    begin
      case Tecla of
        #13, #32: { Enter o Espacio }
          begin
            Indice := SelTemp;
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

  RestaurarRectangulo(X, YLista, AnchoLista, AltoLista, Buf);
  Enfocado := False;
  TextAttr := AttrAnt;
  Dibujar;
  Editar := Confirmado;
end;

end.
