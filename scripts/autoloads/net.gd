extends Node
## Autoload Net: Vorbereitung auf Koop (P2-13), noch ohne Netzwerkcode.
## Spielrelevanter Zustand (Alien, Director, StimulusBus, PowerGrid, EscapeManager,
## Item-Verteilung) ändert sich nur, wenn is_authority() gilt. Solo ist immer Host.
## Später: true nur auf dem Host (multiplayer.is_server()), Clients schicken Anfragen per RPC.


func is_authority() -> bool:
	return true
