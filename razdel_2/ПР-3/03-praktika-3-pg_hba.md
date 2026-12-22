# Пример конфигурации pg_hba.conf

Учебный пример для основной части практики 3. Правила требуют адаптации к серверу. Этот пример на сервер не применялся.

## Правила и пояснения

```conf
# pg_hba.conf проверяется сверху вниз; первое совпавшее правило решает вход.

# Примеры временных правил trust для локального стенда:
# host  all  user_scram  127.0.0.1/32  trust
# host  all  user_scram  ::1/128       trust

# Тест MD5 для пользователя с MD5-верификатором:
# host  all  user_md5    127.0.0.1/32  md5
# host  all  user_md5    ::1/128       md5

# Финальный ориентир для стенда. Сначала точные локальные правила,
# затем разрешённая сеть, затем явный отказ остального TCP.
local  all  postgres                    peer
local  all  all                         scram-sha-256
host   all  all  127.0.0.1/32           scram-sha-256
host   all  all  ::1/128                scram-sha-256
# Пример правила для доверенной сети:
# host  all  all  192.168.1.0/24        scram-sha-256
host   all  all  0.0.0.0/0              reject
host   all  all  ::/0                   reject
```


## Конфигурация временного проверочного кластера

Эти варианты использовались только при итоговой проверке. Они не являются копией конфигурации основного сервера. В строке peer имя пользователя ОС заменено обозначением для пояснения.

### Исходный вариант

```conf
local all postgres trust
local all all scram-sha-256
```

### Итоговый вариант

```conf
local all postgres trust
local auth_practice user_trust trust
local auth_practice user_md5 md5
local auth_practice user_scram scram-sha-256
local auth_practice <пользователь_ОС> peer
local all all reject
```

Правила trust предназначены только для временного изолированного опыта. Кластер не принимал TCP-подключений. Для рабочего сервера такая конфигурация не рекомендуется.
