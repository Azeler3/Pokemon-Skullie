class LightingEngine

  attr_accessor :sprite

  WHITE = Color.new(255, 255, 255)
  BLACK = Color.new(0, 0, 0)

  def initialize(map, viewport)
    @sprite = Sprite.new(viewport)
    @sprite.z = 2000
    @bitmap = Bitmap.new(map.width, map.height)
    @sprite.bitmap = @bitmap
    @sprite.zoom_x = Game_Map::TILE_WIDTH
    @sprite.zoom_y = Game_Map::TILE_HEIGHT
    @sprite.opacity = 200
    @occlusionBitmap = Bitmap.new(map.width, map.height)
    @occlusionBitmap.fill_rect(0, 0, @occlusionBitmap.width, @occlusionBitmap.height, BLACK)
    @map = map
    @computing = false
    @lightSources = []
    @ambientLight = Color.new(0, 0, 0)
  end

  class LightSource
    attr_accessor :x
    attr_accessor :y
    attr_accessor :strength
    attr_accessor :isSun

    def initialize(x, y, strength, isSun)
      @x = x
      @y = y
      @strength = strength
      @isSun = isSun
    end
  end

  def update
    return if disposed?
    @sprite.x = -@map.display_x/Game_Map::X_SUBPIXELS
    @sprite.y = -@map.display_y/Game_Map::Y_SUBPIXELS
  end

  def opacity=(value)
    @sprite.opacity = value
  end

  def dispose
    return if disposed?
    @sprite.bitmap.dispose if @sprite.bitmap
    @sprite.dispose
  end

  def disposed?
    return @sprite.nil? || @sprite.disposed?
  end

  def addLightSource(x, y, strength, isSun)
    @lightSources.push(LightSource.new(x, y, strength, isSun))
    recalcLighting
  end

  def startComputing
    @computing = true
    recalcLighting
  end

  def setAmbientLight(levelOrColor)
    if levelOrColor.is_a?(:Integer)
      @ambientLight = Color.new(0, 0, 0, levelOrColor)
    elsif levelOrColor.is_a?(:Color)
      @ambientLight = levelOrColor
    end
    recalcLighting
  end

  def addOccluder(x, y, sizeX, sizeY)
    @occlusionBitmap.fill_rect(x, y, sizeX, sizeY, WHITE)
  end

  def removeOccluder(x, y, sizeX, sizeY)
    @occlusionBitmap.fill_rect(x, y, sizeX, sizeY, BLACK)
  end

  def recalcLighting
    return unless @computing
    @bitmap.fill_rect(0, 0, @bitmap.width, @bitmap.height, @ambientLight)
    @lightSources.each do |lightSource|
      @bitmap.width.times do |x|
        @bitmap.height.times do |y|

          linePixels = createLineSegment(x, y, lightSource.x, lightSource.y)
          occluded = false
          linePixels.each do |pixel|
            isSource = pixel[0] == lightSource.x && pixel[1] == lightSource.y
            occluded = @occlusionBitmap.get_pixel(pixel[0], pixel[1]).red > 1 unless isSource
            break if occluded
          end
          next if occluded

          distance = Math.sqrt((x - lightSource.x) ** 2 + (y - lightSource.y) ** 2)
          luminance = (Math.exp(-(2 * distance / lightSource.strength) ** 2)) * 255
          next if luminance <= 1

          oldColor = @bitmap.get_pixel(x,y)
          color = Color.new(
            oldColor.red + luminance,
            oldColor.green + luminance,
            oldColor.blue + luminance
          )          
          @bitmap.set_pixel(x, y, color)
        end
      end
    end
    sprite.update
    echoln("[SKULLIE ENGINE] Lighting successfully recalculated.")
  end

  def createLineSegment(x0, y0, x1, y1)
    dx = (x1 - x0).abs
    sx = x0 < x1 ? 1 : -1
    dy = -(y1 - y0).abs
    sy = y0 < y1 ? 1 : -1
    error = dx + dy

    ret = []

    while true
      ret.push([x0, y0])
      e2 = 2 * error
      if e2 >= dy
        break if x0 == x1
        error = error + dy
        x0 = x0 + sx
      end
      if e2 <= dx
        break if y0 == y1
        error = error + dx
        y0 = y0 + sy
      end
    end

    return ret
  end

end

Events.onSpritesetCreate += proc { |_sender, e|
  spriteset = e[0]
  viewport = e[1]
  map = spriteset.map
  $lightingEngine = LightingEngine.new(map, viewport)
  spriteset.addUserSprite($lightingEngine)
  echoln("[SKULLIE ENGINE] Lighting successfully added")
}