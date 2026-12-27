package states;

class VersionSelectState extends MusicBeatState
{
	// выбранный год, доступен из любого меню: VersionSelectState.year
	public static var year:Int = 2027;
	public static var picked:Bool = false;

	// сюда добавлять/убирать версии
	static final YEARS:Array<Int> = [2026, 2027];
	static final GREEN:FlxColor = 0xFF00FF66;
	static final CHARS:String = "01ABCDEF#$%&<>*";

	var rain:FlxTypedGroup<FlxText>;
	var cards:Array<FlxSprite> = [];
	var labels:Array<FlxText> = [];
	var title:FlxText;

	var curSelected:Int = 1;
	var chosen:Bool = false;
	var typed:Float = 0;
	static final TITLE:String = "> TIME MACHINE: SELECT VERSION_";

	// Неделя относится к 2027, если у неё есть сложность "2027".
	// Иначе год берётся из имени файла: weekm2026.json, weekm2027.json.
	public static function weekAllowed(name:String):Bool
	{
		var week = backend.WeekData.weeksLoaded.get(name);
		if (week != null && week.difficulties != null)
			for (diff in week.difficulties.split(','))
				if (diff.trim() == '2027') return year == 2027;
		return name.indexOf(Std.string(year)) != -1;
	}

	// в моде одна сложность: "2027" для версии 2027, иначе Hard
	public static function pickDifficulty()
	{
		if (year == 2027 && backend.Difficulty.list.contains('2027')) backend.Difficulty.list = ['2027'];
		else if (backend.Difficulty.list.contains('Hard')) backend.Difficulty.list = ['Hard'];
	}

	override function create()
	{
		super.create();
		add(new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF001A08));

		// "матричный дождь"
		rain = new FlxTypedGroup<FlxText>();
		add(rain);
		for (i in 0...40)
		{
			var column = new FlxText(i * 32, FlxG.random.float(-700, 0), 32, randomColumn(), 20);
			column.setFormat(Paths.font("vcr.ttf"), 20, GREEN, CENTER);
			column.alpha = FlxG.random.float(0.1, 0.45);
			column.velocity.y = FlxG.random.float(80, 260);
			rain.add(column);
		}

		title = new FlxText(0, 80, FlxG.width, "", 40);
		title.setFormat(Paths.font("vcr.ttf"), 40, GREEN, CENTER);
		add(title);

		for (i in 0...YEARS.length)
		{
			var card = new FlxSprite().makeGraphic(360, 240, FlxColor.WHITE);
			card.x = FlxG.width / 2 + (i - YEARS.length / 2) * 440 + 40;
			card.y = 260;
			cards.push(card);
			add(card);

			var label = new FlxText(card.x, card.y + 85, card.width, Std.string(YEARS[i]), 64);
			label.setFormat(Paths.font("vcr.ttf"), 64, GREEN, CENTER);
			labels.push(label);
			add(label);
		}

		var hint = new FlxText(0, FlxG.height - 60, FlxG.width, "CLICK A YEAR  /  ARROWS + ENTER", 20);
		hint.setFormat(Paths.font("vcr.ttf"), 20, GREEN, CENTER);
		add(hint);

		// музыка машины времени: music/timemachineost.ogg
		var theme = Paths.music('timemachineost');
		if (theme != null) FlxG.sound.playMusic(theme, 0.8);

		FlxG.mouse.visible = true;
		changeSelection(0);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		// печатающийся заголовок
		typed = Math.min(typed + elapsed * 25, TITLE.length);
		title.text = TITLE.substr(0, Std.int(typed));

		for (column in rain)
		{
			if (column.y > FlxG.height)
			{
				column.text = randomColumn();
				column.y = -column.height;
			}
		}

		for (i in 0...cards.length)
		{
			var target:Float = (i == curSelected) ? 1.12 : 0.95;
			var scale:Float = FlxMath.lerp(target, cards[i].scale.x, Math.exp(-elapsed * 12));
			cards[i].scale.set(scale, scale);
			labels[i].scale.set(scale, scale);
		}

		if (chosen) return;

		for (i in 0...cards.length)
		{
			if (!FlxG.mouse.overlaps(cards[i])) continue;
			if (i != curSelected) changeSelection(i - curSelected);
			if (FlxG.mouse.justPressed) choose();
		}

		if (controls.UI_LEFT_P) changeSelection(-1);
		if (controls.UI_RIGHT_P) changeSelection(1);
		if (controls.ACCEPT) choose();
	}

	function changeSelection(change:Int)
	{
		if (change != 0) FlxG.sound.play(Paths.sound('scrollMenu'));
		curSelected = FlxMath.wrap(curSelected + change, 0, YEARS.length - 1);

		for (i in 0...cards.length)
		{
			var selected:Bool = (i == curSelected);
			cards[i].color = selected ? GREEN : 0xFF003D18;
			labels[i].color = selected ? FlxColor.BLACK : GREEN;
		}
	}

	function choose()
	{
		if (chosen) return;
		chosen = true;
		year = YEARS[curSelected];

		FlxG.sound.play(Paths.sound('confirmMenu'));
		picked = true;
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.9);
		FlxG.camera.flash(GREEN, 0.5);
		FlxG.camera.shake(0.01, 0.8);
		FlxTween.tween(FlxG.camera, {zoom: 2.5}, 1, {ease: FlxEase.expoIn});

		new FlxTimer().start(1, function(tmr:FlxTimer)
		{
			FlxG.mouse.visible = false;
			// заставка проигрывается заново, уже с музыкой и картинками выбранного года
			if (FlxG.sound.music != null)
			{
				FlxG.sound.music.stop();
				FlxG.sound.music = null;
			}
			TitleState.initialized = false;
			TitleState.closedState = false;
			MusicBeatState.switchState(new TitleState());
		});
	}

	static function randomColumn():String
	{
		var text:String = "";
		for (i in 0...FlxG.random.int(8, 22))
			text += CHARS.charAt(FlxG.random.int(0, CHARS.length - 1)) + "\n";
		return text;
	}
}
