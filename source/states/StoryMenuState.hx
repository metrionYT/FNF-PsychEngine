package states;

import backend.WeekData;
import backend.Highscore;
import backend.Song;

import objects.MenuPic;

import substates.GameplayChangersSubstate;
import substates.ResetScoreSubState;

// Сторимод: слева список недель, справа картинка 4:3. Сложность одна.
class StoryMenuState extends MusicBeatState
{
	public static var weekCompleted:Map<String, Bool> = new Map<String, Bool>();
	private static var curWeek:Int = 0;

	var loadedWeeks:Array<WeekData> = [];
	var weekTexts:Array<FlxText> = [];
	var art:MenuPic;
	var scoreText:FlxText;
	var trackText:FlxText;

	var curDifficulty:Int = 0;

	// слайд-шоу: week_<неделя>_1.png, _2.png и т.д.
	var frameCount:Int = 0;
	var frameIndex:Int = 0;
	var frameTime:Float = 0;
	var selectedWeek:Bool = false;

	override function create()
	{
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();

		PlayState.isStoryMode = true;
		WeekData.reloadWeekFiles(true);
		persistentUpdate = persistentDraw = true;

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("In the Menus", null);
		#end

		for (name in WeekData.weeksList)
		{
			var week:WeekData = WeekData.weeksLoaded.get(name);
			if (!VersionSelectState.weekAllowed(name)) continue;
			if (weekIsLocked(name) && week.hiddenUntilUnlocked) continue;
			loadedWeeks.push(week);
		}
		if (curWeek >= loadedWeeks.length) curWeek = 0;

		WeekData.setDirectoryFromWeek();
		var bg = new FlxSprite().loadGraphic(Paths.image(MenuPic.hasArt('story_bg') ? 'custom/story_bg' : 'menuDesat'));
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.setGraphicSize(Std.int(FlxG.width * 1.1), Std.int(FlxG.height * 1.1));
		bg.updateHitbox();
		bg.screenCenter();
		bg.scrollFactor.set(0.5, 0.5);
		if (!MenuPic.hasArt('story_bg')) bg.color = 0xFF3A2A6A;
		add(bg);

		for (i in 0...loadedWeeks.length)
		{
			var label:String = loadedWeeks[i].storyName;
			if (label == null || label.length < 1) label = loadedWeeks[i].fileName;
			var text = new FlxText(60, 0, 500, label.toUpperCase(), 36);
			text.setFormat(Paths.font("vcr.ttf"), 36, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			text.borderSize = 3;
			weekTexts.push(text);
			add(text);
		}

		// 4:3
		art = new MenuPic(600, 90, 640, 480);
		art.floatPower = 8;
		add(art);

		scoreText = new FlxText(60, 20, 0, "", 32);
		scoreText.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(scoreText);

		trackText = new FlxText(600, 590, 640, "", 22);
		trackText.setFormat(Paths.font("vcr.ttf"), 22, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(trackText);

		if (loadedWeeks.length < 1)
			trackText.text = "COMING SOON";

		FlxG.mouse.visible = true;
		changeWeek();
		for (i in 0...weekTexts.length)
			weekTexts[i].y = targetY(i);

		add(VersionSelectState.hint("UP/DOWN - week   ENTER - play   CTRL - gameplay changers   RESET - reset score   ESC - back"));
		super.create();
	}

	override function closeSubState()
	{
		persistentUpdate = true;
		changeWeek();
		super.closeSubState();
	}

	inline function targetY(i:Int):Float
		return 330 + (i - curWeek) * 80;

	override function update(elapsed:Float)
	{
		VersionSelectState.swayCamera(elapsed);
		if (FlxG.sound.music != null) Conductor.songPosition = FlxG.sound.music.time;

		if (frameCount > 1)
		{
			frameTime += elapsed;
			if (frameTime >= 1.5)
			{
				frameTime = 0;
				frameIndex = (frameIndex + 1) % frameCount;
				art.load('week_' + loadedWeeks[curWeek].fileName + '_' + (frameIndex + 1), 0xFF2563EB);
				art.bump(0.05);
			}
		}

		var smooth:Float = Math.exp(-elapsed * 12);
		for (i in 0...weekTexts.length)
		{
			var text = weekTexts[i];
			text.y = FlxMath.lerp(targetY(i), text.y, smooth);
			text.x = FlxMath.lerp(i == curWeek ? 90 : 60, text.x, smooth);
			text.visible = text.y > 60 && text.y < FlxG.height - 40;
		}

		if (!selectedWeek)
		{
			if (controls.UI_UP_P) changeWeek(-1);
			if (controls.UI_DOWN_P) changeWeek(1);
			if (FlxG.mouse.wheel != 0) changeWeek(-FlxG.mouse.wheel);

			// клик по неделе выбирает её, клик по выбранной или по картинке запускает
			if (FlxG.mouse.justPressed && loadedWeeks.length > 0)
			{
				var clicked:Int = -1;
				for (i in 0...weekTexts.length)
					if (weekTexts[i].visible && FlxG.mouse.overlaps(weekTexts[i])) clicked = i;

				if (clicked == curWeek || (clicked < 0 && FlxG.mouse.overlaps(art)))
				{
					selectWeek();
					super.update(elapsed);
					return;
				}
				else if (clicked >= 0) changeWeek(clicked - curWeek);
			}

			if (controls.BACK)
			{
				selectedWeek = true;
				FlxG.mouse.visible = false;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				MusicBeatState.switchState(new MainMenuState());
			}
			else if (loadedWeeks.length > 0)
			{
				if (FlxG.keys.justPressed.CONTROL)
				{
					persistentUpdate = false;
					openSubState(new GameplayChangersSubstate());
				}
				else if (controls.RESET)
				{
					persistentUpdate = false;
					openSubState(new ResetScoreSubState('', curDifficulty, '', PlayState.storyWeek));
				}
				else if (controls.ACCEPT)
					selectWeek();
			}
		}

		super.update(elapsed);
	}

	override function beatHit()
	{
		super.beatHit();
		if (art != null) art.bump(0.03);
	}

	function changeWeek(change:Int = 0)
	{
		if (loadedWeeks.length < 1) return;
		if (change != 0) FlxG.sound.play(Paths.sound('scrollMenu'));
		curWeek = FlxMath.wrap(curWeek + change, 0, loadedWeeks.length - 1);

		var week:WeekData = loadedWeeks[curWeek];
		WeekData.setDirectoryFromWeek(week);
		PlayState.storyWeek = WeekData.weeksList.indexOf(week.fileName);

		Difficulty.loadFromWeek();
		VersionSelectState.pickDifficulty();
		curDifficulty = Std.int(Math.max(0, Difficulty.list.indexOf(Difficulty.getDefault())));

		var locked:Bool = weekIsLocked(week.fileName);
		for (i in 0...weekTexts.length)
			weekTexts[i].color = (i == curWeek) ? (locked ? FlxColor.RED : FlxColor.YELLOW) : 0xFFAAAAAA;

		var pic:String = 'week_' + week.fileName;
		frameCount = 0;
		while (MenuPic.hasArt(pic + '_' + (frameCount + 1))) frameCount++;
		frameIndex = 0;
		frameTime = 0;
		if (frameCount > 0) pic += '_1';
		else if (!MenuPic.hasArt(pic) && MenuPic.hasArt('week_default')) pic = 'week_default';
		art.load(pic, 0xFF2563EB);
		art.slideIn();

		var tracks:Array<String> = [for (song in week.songs) Std.string(song[0])];
		trackText.text = tracks.join('  /  ').toUpperCase();
		scoreText.text = "WEEK SCORE: " + Highscore.getWeekScore(week.fileName, curDifficulty);
	}

	function weekIsLocked(name:String):Bool
	{
		var week:WeekData = WeekData.weeksLoaded.get(name);
		return (!week.startUnlocked && week.weekBefore.length > 0 && (!weekCompleted.exists(week.weekBefore) || !weekCompleted.get(week.weekBefore)));
	}

	function selectWeek()
	{
		var week:WeekData = loadedWeeks[curWeek];
		if (weekIsLocked(week.fileName))
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			return;
		}

		try
		{
			PlayState.storyPlaylist = [for (song in week.songs) Std.string(song[0])];
			PlayState.isStoryMode = true;
			PlayState.storyDifficulty = curDifficulty;

			var diff:String = Difficulty.getFilePath(curDifficulty);
			if (diff == null) diff = '';
			var song:String = PlayState.storyPlaylist[0].toLowerCase();
			PlayState.SONG = Song.loadFromJson(song + diff, song);
			PlayState.campaignScore = 0;
			PlayState.campaignMisses = 0;
		}
		catch (e:Dynamic)
		{
			trace('ERROR! $e');
			FlxG.sound.play(Paths.sound('cancelMenu'));
			return;
		}

		selectedWeek = true;
		FlxG.mouse.visible = false;
		FlxG.sound.play(Paths.sound('confirmMenu'));
		FlxG.camera.flash(FlxColor.WHITE, 0.4);
		art.bump(0.15);

		new FlxTimer().start(1, function(tmr:FlxTimer)
		{
			LoadingState.loadAndSwitchState(new PlayState(), true);
			FreeplayState.destroyFreeplayVocals();
		});

		#if (MODS_ALLOWED && DISCORD_ALLOWED)
		DiscordClient.loadModRPC();
		#end
	}
}
