program Login;

uses Crt, Screen, Field, CheckBox, Button, Alert;

var
  Scr: TScreen;
  Usuario, Clave: PField;
  Recordar: PCheckBox;
  BtnIngresar: PButton;
  Alr: TAlert;
  Ok: Boolean;

begin
  TextBackground(Black);
  TextColor(LightGray);
  ClrScr;

  Scr.InitCentrado('Iniciar Sesion', 38, 15);
  Usuario := Scr.AddField('Usuario:', '', 24);
  Clave := Scr.AddPassword('Clave:', '', 24);
  Recordar := Scr.AddCheckBox('Recordar sesion');
  Recordar^.SetRequerido(False);
  BtnIngresar := Scr.AddButton('Ingresar', BTN_PRIMARY);

  repeat
    Ok := Scr.Ejecutar;
    if Ok then
    begin
      if (Usuario^.GetValor = 'admin') and (Clave^.GetValor = '1234') then
      begin
        Alr.Init('Bienvenido ' + Usuario^.GetValor + '!', ALR_SUCCESS);
        Alr.Mostrar(2000);
        Alr.Done;
        Break;
      end
      else
      begin
        Alr.Init('Usuario o clave incorrectos', ALR_DANGER);
        Alr.Mostrar(2000);
        Alr.Done;
      end;
    end;
  until not Ok;

  Scr.Done;
end.
