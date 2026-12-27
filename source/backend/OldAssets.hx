package backend;

import states.VersionSelectState;

/**
 * Версия 2026: файлы из mods/2026ost заменяют стандартные.
 * Подходят имена с "2026" на конце: menuBG2026.png, freakyMenu2026.ogg,
 * credits2026.txt, папка mainmenu2026.
 */
class OldAssets
{
	static inline var ROOT:String = 'mods/2026ost/';

	public static var active(get, never):Bool;
	static function get_active():Bool
		return VersionSelectState.year == 2026;

	// ищет файл для ключа вида "menuBG" или "mainmenu/menu_story_mode"
	public static function find(key:String, ext:String):String
	{
		#if sys
		if (!active) return null;

		var slash:Int = key.lastIndexOf('/');
		var dir:String = (slash < 0) ? '' : key.substring(0, slash);
		var name:String = key.substring(slash + 1);
		var folder:String = (dir == '') ? '' : dir + '/';

		var names:Array<String> = [folder + name + '2026', folder + name];
		if (dir != '') names.unshift(dir + '2026/' + name);
		if (key == 'menuBG') names.unshift('mainmenubg2026');

		for (base in [ROOT, ROOT + 'images/', ROOT + 'music/', ROOT + 'data/'])
			for (n in names)
				if (sys.FileSystem.exists(base + n + '.' + ext))
					return base + n + '.' + ext;
		#end
		return null;
	}
}
