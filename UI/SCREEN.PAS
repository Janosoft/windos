unit Screen;

interface

uses Crt, Field, Select, TextArea, CheckBox, Radio, Button, Form, Alert;

const
  { Re-exportar constantes utiles para no importar 8 units }
  BTN_PRIMARY   = Button.BTN_PRIMARY;
  BTN_SECONDARY = Button.BTN_SECONDARY;
  BTN_SUCCESS   = Button.BTN_SUCCESS;
  BTN_DANGER    = Button.BTN_DANGER;
  BTN_WARNING   = Button.BTN_WARNING;
  BTN_INFO      = Button.BTN_INFO;
  BTN_DARK      = Button.BTN_DARK;
  BTN_LIGHT     = Button.BTN_LIGHT;

  { Bordes simples (iguales en CP437 y CP850) }
  SCR_VERT  = #179;
  SCR_ESQSD = #191;
  SCR_ESQII = #192;
  SCR_HORIZ = #196;
  SCR_ESQID = #217;
  SCR_ESQSI = #218;

type
  TScreen = object
    X, Y, Ancho, Alto: Integer;
    Titulo: string[50];
    CurX, CurY: Integer;
    AnchoCampoDef: Integer;
    ColorBorde: Byte;
    ColorFondo: Byte;
    ColorTitulo: Byte;
    ValidarAlEnviar: Boolean;
    Frm: TForm;

    constructor Init(AX, AY, AAncho, AAlto: Integer; ATitulo: string);
    constructor InitCentrado(ATitulo: string; AAncho, AAlto: Integer);
    destructor Done; virtual;

    procedure SetColores(ABorde, AFondo, ATitulo: Byte);
    procedure SetValidarAlEnviar(AValidar: Boolean);
    procedure Espacio(Filas: Integer);

    function AddField(AEtiqueta, APlaceholder: string;
      AAncho: Integer): PField;
    function AddPassword(AEtiqueta, APlaceholder: string;
      AAncho: Integer): PField;
    function AddNumber(AEtiqueta, APlaceholder: string;
      AAncho: Integer): PField;
    function AddDate(AEtiqueta: string): PField;
    function AddSelect(AEtiqueta: string; AAncho: Integer): PSelect;
    function AddTextArea(AEtiqueta, APlaceholder: string;
      AAncho, AAlto: Integer): PTextArea;
    function AddCheckBox(AEtiqueta: string): PCheckBox;
    function AddRadio(AEtiqueta: string): PRadio;
    procedure AddRadioOpcion(Rad: PRadio; AOpcion: string);
    function AddButton(ATexto: string; AVariante: Byte): PButton;

    procedure DibujarMarco; virtual;
    procedure Dibujar; virtual;
    function Ejecutar: Boolean; virtual;
  end;

implementation

function MaxInt(A, B: Integer): Integer;
begin
  if A > B then MaxInt := A else MaxInt := B;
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

{ ======================== TScreen ======================== }

constructor TScreen.Init(AX, AY, AAncho, AAlto: Integer; ATitulo: string);
begin
  X := MaxInt(1, AX);
  Y := MaxInt(1, AY);
  Ancho := MaxInt(24, AAncho);
  Alto := MaxInt(8, AAlto);
  Titulo := ATitulo;

  CurX := X + 3;
  CurY := Y + 2;
  AnchoCampoDef := Ancho - 8;

  ColorBorde := LightGray;
  ColorFondo := Black;
  ColorTitulo := Yellow;
  ValidarAlEnviar := True;

  Frm.Init;
end;

constructor TScreen.InitCentrado(ATitulo: string; AAncho, AAlto: Integer);
var
  AnchoPant, AltoPant, AX, AY: Integer;
begin
  AnchoPant := Lo(WindMax) + 1;
  AltoPant := Hi(WindMax) + 1;
  AX := MaxInt(1, (AnchoPant - AAncho) div 2 + 1);
  AY := MaxInt(1, (AltoPant - AAlto) div 2 + 1);
  Init(AX, AY, AAncho, AAlto, ATitulo);
end;

destructor TScreen.Done;
var
  I: Integer;
begin
  for I := 1 to Frm.CantControles do
  begin
    case Frm.Controles[I].Tipo of
      FRM_FIELD:    Dispose(PField(Frm.Controles[I].Ptr), Done);
      FRM_SELECT:   Dispose(PSelect(Frm.Controles[I].Ptr), Done);
      FRM_TEXTAREA: Dispose(PTextArea(Frm.Controles[I].Ptr), Done);
      FRM_CHECKBOX: Dispose(PCheckBox(Frm.Controles[I].Ptr), Done);
      FRM_RADIO:    Dispose(PRadio(Frm.Controles[I].Ptr), Done);
      FRM_BUTTON:   Dispose(PButton(Frm.Controles[I].Ptr), Done);
    end;
  end;
  Frm.Done;
end;

procedure TScreen.SetColores(ABorde, AFondo, ATitulo: Byte);
begin
  ColorBorde := ABorde;
  ColorFondo := AFondo;
  ColorTitulo := ATitulo;
end;

procedure TScreen.SetValidarAlEnviar(AValidar: Boolean);
begin
  ValidarAlEnviar := AValidar;
end;

procedure TScreen.Espacio(Filas: Integer);
begin
  CurY := CurY + Filas;
end;

function TScreen.AddField(AEtiqueta, APlaceholder: string;
  AAncho: Integer): PField;
var
  P: PField;
  W: Integer;
begin
  if AAncho <= 0 then W := AnchoCampoDef else W := AAncho;
  New(P, Init(CurX, CurY, W, AEtiqueta));
  if APlaceholder <> '' then
    P^.SetPlaceholder(APlaceholder);
  Frm.AgregarField(P^);
  if AEtiqueta <> '' then
    CurY := CurY + 3
  else
    CurY := CurY + 2;
  AddField := P;
end;

function TScreen.AddPassword(AEtiqueta, APlaceholder: string;
  AAncho: Integer): PField;
var
  P: PField;
begin
  P := AddField(AEtiqueta, APlaceholder, AAncho);
  P^.SetTipo(FLD_PASSWORD);
  AddPassword := P;
end;

function TScreen.AddNumber(AEtiqueta, APlaceholder: string;
  AAncho: Integer): PField;
var
  P: PField;
begin
  P := AddField(AEtiqueta, APlaceholder, AAncho);
  P^.SetTipo(FLD_NUMERO);
  AddNumber := P;
end;

function TScreen.AddDate(AEtiqueta: string): PField;
var
  P: PField;
begin
  P := AddField(AEtiqueta, 'DD/MM/AAAA', 12);
  P^.SetTipo(FLD_FECHA);
  AddDate := P;
end;

function TScreen.AddSelect(AEtiqueta: string; AAncho: Integer): PSelect;
var
  P: PSelect;
  W: Integer;
begin
  if AAncho <= 0 then W := AnchoCampoDef else W := AAncho;
  New(P, Init(CurX, CurY, W, AEtiqueta));
  Frm.AgregarSelect(P^);
  if AEtiqueta <> '' then
    CurY := CurY + 3
  else
    CurY := CurY + 2;
  AddSelect := P;
end;

function TScreen.AddTextArea(AEtiqueta, APlaceholder: string;
  AAncho, AAlto: Integer): PTextArea;
var
  P: PTextArea;
  W: Integer;
begin
  if AAncho <= 0 then W := AnchoCampoDef else W := AAncho;
  New(P, Init(CurX, CurY, W, AAlto, AEtiqueta));
  if APlaceholder <> '' then
    P^.SetPlaceholder(APlaceholder);
  Frm.AgregarTextArea(P^);
  CurY := CurY + AAlto + 3;
  if AEtiqueta <> '' then
    Inc(CurY);
  AddTextArea := P;
end;

function TScreen.AddCheckBox(AEtiqueta: string): PCheckBox;
var
  P: PCheckBox;
begin
  New(P, Init(CurX, CurY, AEtiqueta));
  Frm.AgregarCheckBox(P^);
  CurY := CurY + 2;
  AddCheckBox := P;
end;

function TScreen.AddRadio(AEtiqueta: string): PRadio;
var
  P: PRadio;
begin
  New(P, Init(CurX, CurY, AEtiqueta));
  Frm.AgregarRadio(P^);
  if AEtiqueta <> '' then
    CurY := CurY + 2
  else
    CurY := CurY + 1;
  AddRadio := P;
end;

procedure TScreen.AddRadioOpcion(Rad: PRadio; AOpcion: string);
begin
  if Rad <> nil then
  begin
    Rad^.AgregarOpcion(AOpcion);
    Inc(CurY);
  end;
end;

function TScreen.AddButton(ATexto: string; AVariante: Byte): PButton;
var
  P: PButton;
begin
  New(P, Init(CurX, CurY, ATexto, AVariante));
  Frm.AgregarButton(P^);
  CurY := CurY + 2;
  AddButton := P;
end;

procedure TScreen.DibujarMarco;
var
  AttrAnt: Byte;
  I, AnchoInt, Izq, Der: Integer;
  TitVis: string;
begin
  AttrAnt := TextAttr;
  AnchoInt := Ancho - 2;

  TextBackground(ColorFondo);
  TextColor(ColorBorde);

  { Borde superior con titulo opcional }
  GotoXY(X, Y);
  if Titulo <> '' then
  begin
    TitVis := ' ' + Copy(Titulo, 1, AnchoInt - 4) + ' ';
    Izq := (AnchoInt - Length(TitVis)) div 2;
    Der := AnchoInt - Length(TitVis) - Izq;
    Write(SCR_ESQSI, RepetirChar(SCR_HORIZ, Izq));
    TextColor(ColorTitulo);
    Write(TitVis);
    TextColor(ColorBorde);
    Write(RepetirChar(SCR_HORIZ, Der), SCR_ESQSD);
  end
  else
    Write(SCR_ESQSI, RepetirChar(SCR_HORIZ, AnchoInt), SCR_ESQSD);

  { Interior }
  for I := 1 to Alto - 2 do
  begin
    GotoXY(X, Y + I);
    Write(SCR_VERT, RepetirChar(' ', AnchoInt), SCR_VERT);
  end;

  { Borde inferior }
  GotoXY(X, Y + Alto - 1);
  Write(SCR_ESQII, RepetirChar(SCR_HORIZ, AnchoInt), SCR_ESQID);

  TextAttr := AttrAnt;
end;

procedure TScreen.Dibujar;
begin
  DibujarMarco;
  Frm.DibujarTodos;
end;

function TScreen.Ejecutar: Boolean;
var
  BtnIdx: Integer;
  Alr: TAlert;
begin
  Dibujar;
  repeat
    BtnIdx := Frm.Ejecutar;
    if BtnIdx = 0 then
    begin
      Ejecutar := False;
      Exit;
    end;

    if (not ValidarAlEnviar) or Frm.ValidarTodos then
    begin
      Ejecutar := True;
      Exit;
    end
    else
    begin
      Alr.Init('Error: revisa los campos en rojo.', ALR_DANGER);
      Alr.Mostrar(1800);
      Alr.Done;
      Frm.SetIndiceActual(1);
    end;
  until False;
end;

end.
