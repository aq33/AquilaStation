// Żandarmeria cz. 2 (F13): skórki pałki ogłuszającej dla wszystkich (Alt+klik, raz na pałkę).
// Wzór: SS220 Paradise code/datums/skins/security_baton_skins.dm (tam dla donatorów, u nas dla każdego, decyzja D56).
// Sprite'y → aquila/icons/obj/security/baton_skins.dmi:
// - stunbaton*: nasza pałka (icons/obj/items_and_weapons.dmi), skopiowana, żeby wszystkie skórki były w jednym pliku,
// - stunbaton_tg*: tgstation/tgstation icons/obj/weapons/baton.dmi (stunbaton*), licencja CC BY-SA 3.0,
// - desolate_baton*: ss220-space/Paradise icons/obj/weapons/baton.dmi (desolate_baton*), licencja CC BY-SA 3.0.
// Pałka zmienia stan przy włączeniu (_active) i bez ogniwa (_nocell), więc skórka podmienia bazę stanu, a nie sam icon_state.
// Rewolwer detektywa ma już swoje skórki (code/modules/projectiles/guns/ballistic/revolver.dm).

/obj/item/melee/baton
	icon = 'aquila/icons/obj/security/baton_skins.dmi'
	unique_reskin = list(
		"Klasyczna" = "stunbaton",
		"Nowoczesna" = "stunbaton_tg",
		"Futurystyczna" = "desolate_baton",
	)

// Poganiacz i jego podtypy mają własne grafiki w starym pliku i nie mają skórek
/obj/item/melee/baton/cattleprod
	icon = 'icons/obj/items_and_weapons.dmi'
	unique_reskin = null

/obj/item/melee/baton/update_icon()
	. = ..()
	if(!current_skin || !LAZYACCESS(unique_reskin, current_skin))
		return
	// Rdzeń składa stan z initial(icon_state) i przyrostka (_active, _nocell); podmieniamy bazę na bazę skórki
	icon_state = "[unique_reskin[current_skin]][copytext(icon_state, length(initial(icon_state)) + 1)]"

/obj/item/melee/baton/reskin_obj(mob/M)
	. = ..()
	update_icon()
