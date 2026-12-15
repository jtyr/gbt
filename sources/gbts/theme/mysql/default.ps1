# Default theme of the MySQL prompt for PowerShell (see default.sh).
$Env:GBT_CARS = GbtFwdSetting 'GBT__THEME_MYSQL_CARS' 'Os, Time, Hostname, Dir, Sign'

$Env:GBT_CAR_OS_NAME = 'mysql'

$Env:GBT_CAR_TIME_FORMAT = ' {{ Time }} '
$Env:GBT_CAR_TIME_TIME_TEXT = '\R:\m:\s'

$Env:GBT_CAR_HOSTNAME_FORMAT = ' {{ User }}@{{ Host }} '
$Env:GBT_CAR_HOSTNAME_USER_FG = 'cyan'
$Env:GBT_CAR_HOSTNAME_USER_TEXT = '\u'
$Env:GBT_CAR_HOSTNAME_HOST_TEXT = [Net.Dns]::GetHostName()

$Env:GBT_CAR_DIR_DIR_TEXT = '\d'

$Env:GBT_CAR_SIGN_FORMAT = ' {{ User }} '
$Env:GBT_CAR_SIGN_USER_TEXT = '>'

$Env:GBT_SHELL = 'bash'
