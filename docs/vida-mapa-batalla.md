# Vida coherente entre mapa y batalla

HealthBarUI.setup recibe primero vida actual y después vida máxima. El mapa las pasaba al revés, mientras PlayerVisual usaba el orden correcto. Con 23 de 50 puntos, el mapa terminaba mostrando 23/23 en lugar de 23/50. Se corrigió la llamada del mapa.

Al descansar se actualizaba la vida persistente, pero el mapa se redibujaba sin refrescar el HUD. Ahora render_map actualiza las barras, por lo que el descanso y cualquier redibujado tras cambios de estado muestran la vida vigente. La barra de cordura también recibe su máximo real al inicializarse.

No cambian las cantidades de daño o curación ni el formato de guardado. No se modifican partidas existentes.

La prueba health_regression ejecuta transiciones reales de escenas y comprueba tanto la etiqueta numérica como la proporción de la barra: 23/50 inicial, 43/50 tras descanso, 35/50 tras daño y regreso al mapa, cambios de vida máxima por evento, recarga y nueva batalla con el máximo reducido. Se incluyen límites de vida cero y máxima. El ejecutor tests/run_regressions.py incluye esta prueba.
