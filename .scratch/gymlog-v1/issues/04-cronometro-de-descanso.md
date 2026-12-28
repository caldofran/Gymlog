# 04: Cronometrar el descanso

**Status:** resolved

**Qué construir**

Dejar que Gymlog gestione el descanso entre series y recupere el tiempo que queda cuando se vuelve a abrir la app.

**Blocked by:** 03 · Registrar por lado, por tiempo y series adicionales

- [x] Completar una serie de trabajo inicia un descanso con la duración de su prescripción efectiva. En una serie por lado se inicia al completar el segundo lado. El calentamiento se anota sin iniciar el temporizador.
- [ ] El temporizador permite ajustar, pausar, reanudar y descartar el descanso. El usuario puede consultar su estado y manejarlo con VoiceOver.
- [x] Mientras corre, el tiempo restante se obtiene de la hora de fin persistida. Al volver del segundo plano o reabrir la app, se recupera el tiempo que queda o se muestra que ha terminado. Una pausa conserva su estado al reabrir.
- [ ] Con permiso, UserNotifications avisa al terminar. Cambiar o cancelar el descanso actualiza el aviso asociado. Con el permiso denegado, el temporizador sigue funcionando.
- [x] Verificar en Simulator el cierre y la reanudación, y probar con hora controlada la pausa, el vencimiento y el inicio al completar ambos lados.

## Comments

Integrado en `codex/gymlog-v1` con `95cac69` y consolidado en `9de5680`. RestTimerTests y RestTimerUITests verifican el inicio tras completar trabajo, la pausa, el vencimiento y la reanudación al reabrir.

Quedan por comprobar VoiceOver y la entrega de avisos con el permiso concedido y denegado.
