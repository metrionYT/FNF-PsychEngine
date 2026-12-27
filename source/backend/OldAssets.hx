package backend;

import states.VersionSelectState;

/**
 * Файлы меню для каждого года.
 * 2021: только стандартные файлы Psych Engine (моды меню не меняют).
 * 2026 / 2027: файлы из mods/2026ost и mods/2027ost, имя с годом на конце:
 * menuBG2027.png, freakyMenu2027.ogg, logoBumpin2027.png/.xml, credits2027.txt
 */
class OldAssets
{
	// true, если нужны классические меню Psych
	public static var active(get, never):Bool;
	static function get_active():Bool
		return VersionSelectState.year != 2027;

	static final MENU_KEYS:Array<String> = ['menuBG', 'menuBGBlue', 'menuBGMagenta', 'menuDesat', 'logoBumpin', 'gfDanceTitle', 'freakyMenu'];

	// ищет файл для ключа вида "menuBG" или "mainmenu/menu_story_mode"
	public static function find(key:String, ext:String):String
	{
		#if sys
		var year:Int = VersionSelectState.year;

		if (year == 2021)
		{
			if (!MENU_KEYS.contains(key) && !StringTools.startsWith(key, 'mainmenu/')) return null;
			var stock:String = 'assets/shared/' + (ext == 'ogg' ? 'music/' : 'images/') + key + '.' + ext;
			return sys.FileSystem.exists(stock) ? stock : null;
		}

		var slash:Int = key.lastIndexOf('/');
		var dir:String = (slash < 0) ? '' : key.substring(0, slash);
		var name:String = key.substring(slash + 1);
		var folder:String = (dir == '') ? '' : dir + '/';

		var names:Array<String> = [folder + name + year, folder + name];
		if (dir != '') names.unshift(dir + year + '/' + name);
		if (key == 'menuBG') names.unshift('mainmenubg' + year);

		var root:String = 'mods/' + year + 'ost/';
		for (base in [root, root + 'images/', root + 'music/', root + 'data/'])
			for (n in names)
				if (sys.FileSystem.exists(base + n + '.' + ext))
					return base + n + '.' + ext;
		#end
		return null;
	}
}
