package objects;

import openfl.utils.AssetType;

/**
 * Картинка для кастомных меню.
 * Берёт images/custom/<имя>.png (из mods или assets/shared).
 * Если рядом есть <имя>.xml (Sparrow), картинка анимируется.
 * Если файла нет, рисует заглушку с именем нужного файла.
 */
class MenuPic extends FlxSprite
{
	public var homeX:Float;
	public var homeY:Float;
	public var floatPower:Float = 0; // покачивание вверх-вниз, в пикселях
	public var boxWidth:Int;
	public var boxHeight:Int;

	var baseScaleX:Float = 1;
	var baseScaleY:Float = 1;
	var time:Float = 0;
	var bumpPower:Float = 0;
	var current:String = null;

	public function new(x:Float, y:Float, w:Int, h:Int)
	{
		super(x, y);
		homeX = x;
		homeY = y;
		boxWidth = w;
		boxHeight = h;
	}

	public static function hasArt(name:String):Bool
		return Paths.fileExists('images/custom/$name.png', AssetType.IMAGE);

	public function load(name:String, color:FlxColor, ?text:String):MenuPic
	{
		var key:String = Mods.currentModDirectory + '/' + name;
		if (current == key) return this;
		current = key;

		if (hasArt(name))
		{
			if (Paths.fileExists('images/custom/$name.xml', AssetType.TEXT))
			{
				frames = Paths.getSparrowAtlas('custom/$name');
				animation.add('idle', [for (i in 0...frames.frames.length) i], 24, true);
				animation.play('idle');
			}
			else loadGraphic(Paths.image('custom/$name'));
			antialiasing = ClientPrefs.data.antialiasing;
		}
		else
		{
			makeGraphic(boxWidth, boxHeight, color, true);
			var label = new FlxText(0, 0, boxWidth - 20, (text != null) ? text : 'custom/$name.png', 22);
			label.setFormat(Paths.font("vcr.ttf"), (text != null) ? 36 : 22, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			label.drawFrame(true);
			stamp(label, 10, Std.int((boxHeight - label.height) / 2));
			label.destroy();
		}

		setGraphicSize(boxWidth, boxHeight);
		updateHitbox();
		baseScaleX = scale.x;
		baseScaleY = scale.y;
		return this;
	}

	// въезд сбоку при смене картинки
	public function slideIn(fromX:Float = 120)
	{
		x = homeX + fromX;
		alpha = 0;
	}

	// подпрыгивание в такт
	public function bump(power:Float = 0.05)
		bumpPower = power;

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;

		var smooth:Float = Math.exp(-elapsed * 10);
		x = FlxMath.lerp(homeX, x, smooth);
		y = homeY + Math.sin(time * 2) * floatPower;
		alpha = FlxMath.lerp(1, alpha, smooth);

		bumpPower = FlxMath.lerp(0, bumpPower, smooth);
		scale.set(baseScaleX * (1 + bumpPower), baseScaleY * (1 + bumpPower));
	}
}
