ANIMACIONES ACTIVAS DE LADY VELVET

approved_animations.png es una copia exacta de la imagen adjunta por el usuario:
Imagen de ChatGPT 15 nov 2026, 10_51_28.png. No se han alterado sus pixeles.

La escena usa AnimatedSprite2D y character_frames.tres: 6 filas de 8 dibujos,
en orden reposo, caminar, salto, caida, aterrizaje y escalada. Salto, caida y
aterrizaje no repiten el ciclo. Reposo, caminar y escalada si lo repiten.
El modelo articulado anterior no esta conectado a la escena.

Cada dibujo conserva la misma escala (0.6). Sus puntos de apoyo se registran
por fotograma para compensar el espacio transparente desigual de la hoja.
El bajo del vestido queda a y=64, igual que la base del cuerpo de 56 x 128.
La animacion nunca desplaza ni redimensiona la colision. Al girar, tambien se
refleja la compensacion horizontal. El origen sigue en el centro del cuerpo,
conservando el punto de aplicacion del efecto de muerte existente.

velvet_sprite.gd adapta la marcha y la escalada a la velocidad real, conserva
el fotograma al detener la escalada y congela el dibujo al morir. Los SFX y la
musica conservan sus controladores. clean_edge.gdshader oculta el polvo de
opacidad minima en los margenes, sin editar la hoja original.

El enganche a paredes se realiza mediante movimiento con colision, sin saltos
instantaneos de posicion. Al descender sobre un suelo se suelta la escalada,
y una colision diagonal conserva el movimiento libre paralelo a la superficie.

VALIDACION (ejecutar desde el proyecto con Godot)
--headless --audio-driver WASAPI --script res://tests/character_rig_smoke.gd
Comprueba los 48 apoyos en ambas orientaciones, pausa/reanudacion, final de
aterrizaje, muerte, paredes, esquinas, enganche y suelo de escalada y murcielago.
El nombre historico del test se conserva, pero ahora valida AnimatedSprite2D.

--rendering-method gl_compatibility --script res://tests/preview_character_frames.gd
Guarda una vista estatica con la colision en .godot/verification/character_frames.png.
No recorre el nivel automaticamente. La sensacion de juego queda para prueba manual.

Para regenerar character_frames.tres tras sustituir la hoja:
--headless --script res://tests/build_character_frames.gd
