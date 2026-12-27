package states;

import flixel.FlxObject;
import flixel.addons.transition.FlxTransitionableState;
import flixel.effects.FlxFlicker;
import lime.app.Application;
import states.editors.MasterEditorMenu;
import options.OptionsState;
import objects.MenuPic;

class MainMenuState extends MusicBeatState
{
	public static var psychEngineVersion:String = '0.7.3'; // This is also used for Discord RPC
	public static var curSelected:Int = 0;

	var menuItems:FlxTypedGroup<MenuPic>;

	var optionShit:Array<String> = [
		'story_mode',
		'freeplay',
		'credits',
		'options'
	];

	// цвета заглушек, по порядку кнопок
	static final COLORS:Array<FlxColor> = [0xFFE0457B, 0xFF3B82F6, 0xFF10B981, 0xFFF59E0B, 0xFF8B5CF6, 0xFF64748B];

	var art:MenuPic;
	var selectedSomethin:Bool = false;

	override function create()
	{
		#if MODS_ALLOWED
		Mods.pushGlobalMods();
		#end
		Mods.loadTopMod();

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("In the Menus", null);
		#end

		transIn = FlxTransitionableState.defaultTransIn;
		transOut = FlxTransitionableState.defaultTransOut;

		persistentUpdate = persistentDraw = true;

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image(MenuPic.hasArt('main_bg') ? 'custom/main_bg' : 'menuBG'));
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.setGraphicSize(FlxG.width, FlxG.height);
		bg.updateHitbox();
		add(bg);

		art = new MenuPic(580, 40, 700, 700); // низ уходит за экран, чтобы не висел в воздухе
		art.floatPower = 12;
		add(art);

		menuItems = new FlxTypedGroup<MenuPic>();
		add(menuItems);

		var spacing:Float = 600 / optionShit.length;
		for (i in 0...optionShit.length)
		{
			var item = new MenuPic(40 + i * 20, 70 + i * spacing, 500, 125);
			item.load('btn_' + optionShit[i], COLORS[i % COLORS.length], optionShit[i].replace('_', ' ').toUpperCase());
			item.slideIn(-500 - i * 200);
			menuItems.add(item);
		}

		var info:FlxText = new FlxText(12, FlxG.height - 24, 0, "VERSION " + VersionSelectState.year + "  /  ESC - TIME MACHINE", 16);
		info.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(info);

		FlxG.mouse.visible = true;
		if (curSelected >= optionShit.length) curSelected = 0;
		changeItem();

		#if ACHIEVEMENTS_ALLOWED
		var leDate = Date.now();
		if (leDate.getDay() == 5 && leDate.getHours() >= 18)
			Achievements.unlock('friday_night_play');

		#if MODS_ALLOWED
		Achievements.reloadList();
		#end
		#end

		super.create();
	}

	override function update(elapsed:Float)
	{
		if (FlxG.sound.music != null)
		{
			Conductor.songPosition = FlxG.sound.music.time;
			if (FlxG.sound.music.volume < 0.8)
			{
				FlxG.sound.music.volume += 0.5 * elapsed;
				if (FreeplayState.vocals != null)
					FreeplayState.vocals.volume += 0.5 * elapsed;
			}
		}

		if (!selectedSomethin)
		{
			// мышка: навёл - выбрал, клик - открыл
			for (i in 0...menuItems.members.length)
			{
				if (!FlxG.mouse.overlaps(menuItems.members[i])) continue;
				if (i != curSelected && (FlxG.mouse.justMoved || FlxG.mouse.justPressed))
					changeItem(i - curSelected);
				if (FlxG.mouse.justPressed)
				{
					confirm();
					super.update(elapsed);
					return;
				}
			}

			if (controls.UI_UP_P)
				changeItem(-1);

			if (controls.UI_DOWN_P)
				changeItem(1);

			if (controls.BACK)
			{
				selectedSomethin = true;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				MusicBeatState.switchState(new VersionSelectState());
			}
			else if (controls.ACCEPT)
				confirm();

			#if desktop
			if (controls.justPressed('debug_1'))
			{
				selectedSomethin = true;
				MusicBeatState.switchState(new MasterEditorMenu());
			}
			#end
		}

		super.update(elapsed);
	}

	override function beatHit()
	{
		super.beatHit();
		if (art != null) art.bump(0.04);
	}

	function confirm()
	{
		selectedSomethin = true;
		FlxG.mouse.visible = false;
		FlxG.sound.play(Paths.sound('confirmMenu'));
		FlxFlicker.flicker(menuItems.members[curSelected], 1, 0.06, true);
		art.bump(0.2);

		for (i in 0...menuItems.members.length)
			if (i != curSelected)
				menuItems.members[i].homeX = -600;

		new FlxTimer().start(1, function(tmr:FlxTimer)
		{
			switch (optionShit[curSelected])
			{
				case 'story_mode':
					MusicBeatState.switchState(new StoryMenuState());
				case 'freeplay':
					MusicBeatState.switchState(new FreeplayState());
				#if MODS_ALLOWED
				case 'mods':
					MusicBeatState.switchState(new ModsMenuState());
				#end
				#if ACHIEVEMENTS_ALLOWED
				case 'awards':
					MusicBeatState.switchState(new AchievementsMenuState());
				#end
				case 'credits':
					MusicBeatState.switchState(new CreditsState());
				case 'options':
					MusicBeatState.switchState(new OptionsState());
					OptionsState.onPlayState = false;
					if (PlayState.SONG != null)
					{
						PlayState.SONG.arrowSkin = null;
						PlayState.SONG.splashSkin = null;
						PlayState.stageUI = 'normal';
					}
			}
		});
	}

	function changeItem(huh:Int = 0)
	{
		if (huh != 0) FlxG.sound.play(Paths.sound('scrollMenu'));
		curSelected = FlxMath.wrap(curSelected + huh, 0, optionShit.length - 1);

		for (i in 0...menuItems.members.length)
		{
			var item = menuItems.members[i];
			var selected:Bool = (i == curSelected);
			item.homeX = 40 + i * 20 + (selected ? 70 : 0);
			item.color = selected ? FlxColor.WHITE : 0xFF888888;
			if (selected) item.bump(0.1);
		}

		art.load('art_' + optionShit[curSelected], COLORS[curSelected % COLORS.length]);
		art.slideIn();
	}
}
