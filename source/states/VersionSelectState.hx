package states;

class VersionSelectState extends MusicBeatState
{
	// выбранный год, доступен из любого меню: VersionSelectState.year
	public static var year:Int = 2027;
	public static var picked:Bool = false;

	static final YEARS:Array<Int> = [2021, 2026, 2027];
	static final NAMES:Array<String> = ['VS Metrion V1', 'VS Metrioverse', 'VS Metrioverse V2'];
	static final GREEN:FlxColor = 0xFF00FF66;
	static final CHARS:String = "01ABCDEF#$%&<>*";
	static final BOOT:Array<String> = [
		'> CONNECTING TO TIMELINE...',
		'> BYPASSING FIREWALL... OK',
		'> CHARGING FLUX CORE... 100%',
		'> ACCESS GRANTED. SELECT YEAR_'
	];

	var rain:FlxTypedGroup<FlxText>;
	var cards:Array<FlxSprite> = [];
	var labels:Array<FlxText> = [];
	var names:Array<FlxText> = [];
	var glitches:Array<FlxSprite> = [];
	var console:FlxText;
	var counter:FlxText;

	var curSelected:Int = 2;
	var typed:Float = 0;
	var ready:Bool = false;
	var chosen:Bool = false;
	var rewind:Float = 0;
	var startYear:Int = 2027;
	var shownYear:Int = 2027;
	var arrived:Bool = false;
	var time:Float = 0;

	// название окна и панели задач под выбранную версию
	static function updateTitle()
		lime.app.Application.current.window.title = NAMES[YEARS.indexOf(year)];

	// подпись внизу меню: название версии + управление
	public static function hint(controlsText:String):FlxText
	{
		var text = new FlxText(12, FlxG.height - 24, 0, NAMES[YEARS.indexOf(year)] + '  |  ' + controlsText, 16);
		text.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		text.scrollFactor.set();
		return text;
	}

	// камера мягко тянется за мышкой (только меню 2027)
	public static function swayCamera(elapsed:Float)
	{
		var k:Float = Math.exp(-elapsed * 4);
		FlxG.camera.scroll.x = FlxMath.lerp((FlxG.mouse.screenX - FlxG.width / 2) * 0.03, FlxG.camera.scroll.x, k);
		FlxG.camera.scroll.y = FlxMath.lerp((FlxG.mouse.screenY - FlxG.height / 2) * 0.03, FlxG.camera.scroll.y, k);
	}

	// смешной "код" на фоне, свой список: mods/data/timemachinewords.txt (по строке на строку)
	static function funnyCode():Array<String>
	{
		#if sys
		var path:String = 'mods/data/timemachinewords.txt';
		if (sys.FileSystem.exists(path))
		{
			var lines = [for (line in sys.io.File.getContent(path).split('\n')) if (line.trim() != '') line.trim()];
			if (lines.length > 0) return lines;
		}
		#end
		return [
			'if (homework != null) ignore(homework);',
			'var braincells:Int = 1;',
			'// TODO: fix this later (never)',
			'catch (e) { cry(); }',
			'git commit -m "idk it works"',
			'function study() return false;',
			'if (bug) bug = feature;',
			'throw new Error("skill issue");',
			'for (i in 0...9999) procrastinate();',
			'import brain; // ERROR: not found',
			'// do not touch. nobody knows why',
			'player.miss(); player.blame(keyboard);',
			'if (lag) scream();',
			'while (!sleeping) scroll();',
			'return fridge.check(again);',
			'Sys.println("it works on my pc");',
			'alarm.snooze(); alarm.snooze();',
			'password = "password123"; // secure',
			'try { touchGrass(); } catch (e) {}',
			'sleep.schedule = null;'
		];
	}

	var codeLines:Array<String>;
	var codeGroup:FlxTypedGroup<FlxText>;
	var codeNext:Int = 0;

	function nextCode(line:FlxText)
	{
		var indent:String = ['', '    ', '        '][FlxG.random.int(0, 2)];
		line.text = indent + codeLines[codeNext % codeLines.length];
		codeNext++;
	}

	// Неделя относится к 2027, если у неё есть сложность "2027".
	// Иначе год берётся из имени файла: weekm2021.json, weekm2026.json.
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
		updateTitle();
		startYear = shownYear = year;
		add(new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF001A08));

		// "матричный дождь"
		rain = new FlxTypedGroup<FlxText>();
		add(rain);
		for (i in 0...54)
		{
			var column = new FlxText(i * 24, FlxG.random.float(-700, 0), 24, randomColumn(), 18);
			column.setFormat(Paths.font("vcr.ttf"), 18, GREEN, CENTER);
			column.alpha = FlxG.random.float(0.08, 0.4);
			column.velocity.y = FlxG.random.float(80, 280);
			rain.add(column);
		}

		codeLines = funnyCode();
		FlxG.random.shuffle(codeLines);
		codeGroup = new FlxTypedGroup<FlxText>();
		add(codeGroup);
		// две колонки кода, строки ползут вверх
		for (column in 0...2)
			for (i in 0...18)
			{
				var line = new FlxText(40 + column * 640, 170 + i * 34, 0, '', 18);
				line.setFormat(Paths.font("vcr.ttf"), 18, GREEN, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
				line.velocity.y = -45;
				nextCode(line);
				codeGroup.add(line);
			}

		console = new FlxText(60, 40, FlxG.width - 120, "", 26);
		console.setFormat(Paths.font("vcr.ttf"), 26, GREEN, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(console);

		for (i in 0...YEARS.length)
		{
			var x:Float = FlxG.width / 2 + (i - (YEARS.length - 1) / 2) * 390 - 170;
			var card = new FlxSprite(x, FlxG.height + i * 80).makeGraphic(340, 260, FlxColor.WHITE);
			cards.push(card);
			add(card);

			var label = new FlxText(x, 0, 340, Std.string(YEARS[i]), 84);
			label.setFormat(Paths.font("vcr.ttf"), 84, GREEN, CENTER);
			labels.push(label);
			add(label);

			var name = new FlxText(x, 0, 340, NAMES[i], 26);
			name.setFormat(Paths.font("vcr.ttf"), 26, GREEN, CENTER);
			names.push(name);
			add(name);
		}

		counter = new FlxText(0, FlxG.height / 2 - 120, FlxG.width, "", 200);
		counter.setFormat(Paths.font("vcr.ttf"), 200, GREEN, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		counter.borderSize = 6;
		counter.visible = false;
		add(counter);

		// полосы помех
		for (i in 0...6)
		{
			var bar = new FlxSprite().makeGraphic(FlxG.width, 1, FlxColor.WHITE);
			bar.alpha = 0;
			glitches.push(bar);
			add(bar);
		}

		// строки как на старом мониторе
		var lines = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.TRANSPARENT, true);
		var y:Int = 0;
		while (y < FlxG.height)
		{
			flixel.util.FlxSpriteUtil.drawRect(lines, 0, y, FlxG.width, 2, 0x55000000);
			y += 5;
		}
		add(lines);

		// музыка машины времени: music/timemachineost.ogg
		var theme = Paths.music('timemachineost');
		if (theme != null) FlxG.sound.playMusic(theme, 0.8);

		FlxG.mouse.visible = true;
		changeSelection(0);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;

		for (column in rain)
		{
			if (column.y > FlxG.height)
			{
				column.text = randomColumn();
				column.y = -column.height;
			}
		}

		for (line in codeGroup)
		{
			if (line.y < 140)
			{
				line.y += 18 * 34;
				nextCode(line);
			}
			// тает у верха, чтобы не мешать терминалу
			line.alpha = FlxMath.bound((line.y - 150) / 80, 0, 0.6);
		}

		// помехи
		for (bar in glitches)
		{
			bar.alpha *= Math.exp(-elapsed * 12);
			if (FlxG.random.bool(chosen ? 25 : 1.2))
			{
				bar.y = FlxG.random.float(0, FlxG.height);
				bar.scale.y = FlxG.random.float(2, chosen ? 40 : 12);
				bar.color = FlxG.random.bool() ? GREEN : 0xFFFF2A6D;
				bar.alpha = FlxG.random.float(0.15, 0.6);
			}
		}

		if (chosen)
		{
			updateRewind(elapsed);
			return;
		}

		// загрузка терминала, клик или Enter пропускают
		var full:String = BOOT.join('\n');
		var before:Int = Std.int(typed);
		typed = Math.min(typed + elapsed * 70, full.length);
		if (!ready && before > 3 && (controls.ACCEPT || FlxG.mouse.justPressed)) typed = full.length;
		console.text = full.substr(0, Std.int(typed)) + ((time % 0.6 < 0.3) ? '#' : '');

		var wasReady:Bool = ready;
		ready = typed >= full.length;

		for (i in 0...cards.length)
		{
			var selected:Bool = (i == curSelected);
			var targetY:Float = ready ? (selected ? 260 : 290) + Math.sin(time * 2 + i) * 8 : FlxG.height + 40;
			cards[i].y = FlxMath.lerp(targetY, cards[i].y, Math.exp(-elapsed * 8));

			var target:Float = selected ? 1.1 : 0.9;
			var scale:Float = FlxMath.lerp(target, cards[i].scale.x, Math.exp(-elapsed * 12));
			cards[i].scale.set(scale, scale);
			labels[i].scale.set(scale, scale);
			labels[i].y = cards[i].y + 65;
			names[i].y = cards[i].y + 185;
		}

		if (!ready || !wasReady) return;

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

	// перемотка: цифры года крутятся от текущего к выбранному
	function updateRewind(elapsed:Float)
	{
		rewind += elapsed;

		for (i in 0...cards.length)
		{
			cards[i].y += elapsed * (400 + i * 150) * rewind * 4;
			labels[i].y = cards[i].y + 65;
			names[i].y = cards[i].y + 185;
		}

		var progress:Float = Math.min(1, rewind / 1.8);
		var value:Int = Math.round(FlxMath.lerp(startYear, year, FlxEase.quadInOut(progress)));
		if (startYear == year && progress < 0.85) value = year - FlxG.random.int(1, 9);

		if (value != shownYear)
		{
			shownYear = value;
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.5);
			counter.scale.set(1.25, 1.25);
		}
		counter.text = Std.string(progress >= 1 ? year : value);
		var scale:Float = FlxMath.lerp(1, counter.scale.x, Math.exp(-elapsed * 12));
		counter.scale.set(scale, scale);
		counter.x = FlxG.random.float(-6, 6) * (1 - progress);

		if (progress >= 1 && !arrived)
		{
			arrived = true;
			console.text += '\n> ARRIVED: ' + year;
			FlxG.sound.play(Paths.sound('confirmMenu'));
			FlxG.camera.flash(GREEN, 0.6);
			FlxTween.tween(FlxG.camera, {zoom: 3}, 0.8, {ease: FlxEase.expoIn, startDelay: 0.4});
		}

		if (rewind > 3.1) leave();
	}

	var left:Bool = false;
	function leave()
	{
		if (left) return;
		left = true;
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
	}

	function changeSelection(change:Int)
	{
		if (change != 0) FlxG.sound.play(Paths.sound('scrollMenu'));
		curSelected = FlxMath.wrap(curSelected + change, 0, YEARS.length - 1);

		for (i in 0...cards.length)
		{
			var selected:Bool = (i == curSelected);
			cards[i].color = selected ? GREEN : 0xFF003D18;
			labels[i].color = names[i].color = selected ? FlxColor.BLACK : GREEN;
		}
	}

	function choose()
	{
		if (chosen) return;
		chosen = true;
		picked = true;
		year = YEARS[curSelected];
		updateTitle();

		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(2.5);
		FlxG.sound.play(Paths.sound('confirmMenu'));
		FlxG.camera.flash(GREEN, 0.3);
		FlxG.camera.shake(0.012, 1.8);
		console.text = '> TARGET: ' + year + '\n> ENGAGING TIME DRIVE...';
		counter.text = Std.string(startYear);
		counter.visible = true;
		FlxG.mouse.visible = false;
	}

	static function randomColumn():String
	{
		var text:String = "";
		for (i in 0...FlxG.random.int(8, 24))
			text += CHARS.charAt(FlxG.random.int(0, CHARS.length - 1)) + "\n";
		return text;
	}
}
