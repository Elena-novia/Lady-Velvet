LADY VELVET — ANIMACION CONTINUA

parts.png: arte nuevo de seis piezas, generado con la herramienta de imagen
integrada a partir de andar.png. El prompt completo esta en generation_prompt.txt.
La chaqueta no contiene un brazo adicional: la manga y el antebrazo forman una
sola cadena articulada. Las imagenes originales permanecen en el proyecto.

scripts/character/velvet_rig.gd compone reposo, caminar, salto, caida, aterrizaje
y escalada. La muerte conserva el efecto de color, deformacion y particulas
del controlador existente. Las poses usan pivotes fijos, mezclas suaves y fase
de marcha ligada a la velocidad. Falda y cabello se deforman con mallas;
la mascara y el cuello no se deforman. No se intercambian dibujos de distinto
tamano. La interpolacion de Godot suaviza los movimientos entre pasos de fisica.
La textura tiene mipmaps y bordes transparentes; clean_edge.gdshader elimina
unicamente el polvo de opacidad casi nula fuera de la silueta.

COLISIONES
Se conserva el cuerpo rectangular de 56 x 128 para mantener la compatibilidad
con el nivel. Las suelas se dibujan a y=64; el cabello es decorativo y sobresale
ligeramente del cuerpo. El enganche a una pared avanza con move_and_collide,
sin teletransportar al jugador. El limite superior de escalada deja los pies
por encima de la superficie antes de caminar hacia ella. El ajuste al suelo
es de 6 pixeles. No se han cambiado velocidad, salto, gravedad ni controles.

ARCHIVOS DE INTEGRACION
player.gd, main.tscn, project.godot, scenes/objects/piedra_escalable.gd.
La musica, los volumenes, el respawn y los portales mantienen su logica previa.

VALIDACION
tests/character_rig_smoke.gd comprueba las seis poses, el cierre del ciclo,
pausa/reanudacion al escalar, mezcla de aterrizaje y marcha, apoyo en piedra,
colision contra paredes y apoyo en una plataforma de murcielago escalada.
Ejecutar desde este proyecto:
godot --headless --script res://tests/character_rig_smoke.gd
En Windows puede usarse --audio-driver WASAPI para que el motor libere los
reproductores de audio durante la salida del test.

Las comprobaciones son aisladas: no recorren automaticamente el juego.
Queda la prueba manual de sensacion de movimiento, saltos entre plataformas,
escalada en ambas direcciones, muerte/respawn y victoria/PLAY AGAIN.
