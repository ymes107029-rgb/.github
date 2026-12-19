"""DREAM FARM 遊戲資料單一來源（輸出到 data/*.json，同時供美術生成器使用）"""

SEASON_NAMES = ['春', '夏', '秋', '冬']
CATS = {
    'seed': '種子', 'crop': '農作物', 'fruit': '水果', 'flower': '花卉', 'animal': '動物產品',
    'material': '材料', 'tool': '工具', 'food': '食物', 'furniture': '家具', 'decor': '裝飾品',
    'collectible': '收藏品', 'quest': '任務物品', 'forage': '採集物', 'fish': '魚類',
}

# ------------------------------------------------------------------ 作物
# id, 名稱, 類別, 季節(0春1夏2秋3冬), 成長天數, 再收成天數, 售價, 種子價, 原型, 主色, 副色, 說明
_C = [
    ('carrot', '胡蘿蔔', 'crop', [0], 4, 0, 60, 20, 'root', '#f08a2a', '#4fa84a', '脆甜多汁，春天最受歡迎的根莖蔬菜。'),
    ('potato', '馬鈴薯', 'crop', [0], 5, 0, 80, 30, 'potato', '#c9a15c', '#4a9a44', '什麼料理都百搭的澱粉小幫手。'),
    ('tomato', '番茄', 'crop', [1], 6, 3, 70, 40, 'vine_round', '#e8402e', '#3f9a3e', '陽光味十足，可以持續結果。'),
    ('corn', '玉米', 'crop', [1, 2], 7, 4, 90, 50, 'corn', '#f5d442', '#5aa84a', '金黃飽滿的玉米，夏秋都能種。'),
    ('cabbage', '高麗菜', 'crop', [0, 3], 6, 0, 110, 45, 'cabbage', '#9ad66a', '#5aa84a', '耐寒的圓滾滾蔬菜。'),
    ('pumpkin', '南瓜', 'crop', [2], 8, 0, 200, 80, 'ground_round', '#f08a1e', '#4a9a44', '秋天的象徵，可以煮湯做派。'),
    ('eggplant', '茄子', 'crop', [1, 2], 5, 3, 85, 35, 'vine_long', '#7a3a9a', '#3f9a3e', '紫亮亮的茄子，可持續收成。'),
    ('radish', '白蘿蔔', 'crop', [0, 2, 3], 4, 0, 65, 22, 'root_white', '#f6f4ec', '#4fa84a', '清脆爽口，連冬天都能長。'),
    ('onion', '洋蔥', 'crop', [0, 3], 5, 0, 75, 28, 'onion', '#e8c07a', '#6ab04a', '切的時候會讓人流眼淚。'),
    ('chili', '辣椒', 'crop', [1], 5, 3, 70, 30, 'vine_long', '#d8281e', '#3f9a3e', '辣勁十足的紅辣椒。'),
    ('strawberry', '草莓', 'fruit', [0, 1], 5, 3, 90, 50, 'berry_low', '#e83a4a', '#4a9a44', '酸甜多汁，做蛋糕的最佳主角。'),
    ('blueberry', '藍莓', 'fruit', [1], 6, 3, 85, 60, 'berry_bush', '#4a5ac8', '#3f8a3e', '一顆顆藍紫色的小果實。'),
    ('watermelon', '西瓜', 'fruit', [1], 8, 0, 220, 90, 'ground_stripe', '#3f9a4a', '#e8404a', '夏日消暑聖品。'),
    ('melon', '哈密瓜', 'fruit', [1], 8, 0, 210, 85, 'ground_net', '#e8d88a', '#7ac06a', '香甜柔軟，果肉橘黃。'),
    ('grape', '葡萄', 'fruit', [2], 8, 4, 100, 70, 'trellis', '#8a3aa8', '#4a9a44', '一串串紫色葡萄，需要棚架。'),
    ('apple', '蘋果', 'fruit', [2], 10, 4, 120, 400, 'tree_round', '#e03a3a', '#4a9a44', '果樹，成熟後在秋天結果。'),
    ('orange', '橘子', 'fruit', [3], 10, 4, 110, 380, 'tree_dense', '#f59a1e', '#3f8a3e', '果樹，冬天結出暖暖的橘子。'),
    ('peach', '桃子', 'fruit', [1], 10, 4, 130, 420, 'tree_round', '#ffa890', '#6ab04a', '果樹，夏天結出粉嫩桃子。'),
    ('cherry', '櫻桃', 'fruit', [0], 10, 4, 140, 450, 'tree_cherry', '#c8203a', '#5aa84a', '果樹，春天結成雙成對的櫻桃。'),
    ('banana', '香蕉', 'fruit', [1], 12, 5, 150, 500, 'tree_banana', '#f6dc3a', '#4aa84a', '熱帶風味的果樹，夏天結果。'),
    ('rose', '玫瑰', 'flower', [0, 1, 2], 6, 0, 100, 40, 'f_rose', '#e8305a', '#3f8a3e', '浪漫的紅玫瑰。'),
    ('sunflower', '向日葵', 'flower', [1], 7, 0, 90, 35, 'f_sunflower', '#ffd22a', '#4a9a3e', '永遠朝著太陽微笑。'),
    ('daisy', '雛菊', 'flower', [0, 1], 4, 0, 55, 18, 'f_daisy', '#ffffff', '#5aa84a', '小巧純潔的白色雛菊。'),
    ('tulip', '鬱金香', 'flower', [0], 5, 0, 75, 28, 'f_tulip', '#ff6a8a', '#4aa84a', '杯狀的花朵十分優雅。'),
    ('lavender', '薰衣草', 'flower', [1], 6, 4, 85, 35, 'f_lavender', '#9a7ae0', '#6aa86a', '香氣安神，可持續採收。'),
    ('lily', '百合', 'flower', [0, 1], 6, 0, 95, 38, 'f_lily', '#fff4f0', '#4a9a44', '潔白高雅的喇叭狀花朵。'),
    ('hydrangea', '繡球花', 'flower', [1], 7, 0, 110, 45, 'f_hydrangea', '#6a9af0', '#3f8a3e', '一大團藍色的小花球。'),
    ('violet', '紫羅蘭', 'flower', [2, 3], 5, 0, 70, 25, 'f_violet', '#8a52d8', '#4a9a3e', '耐寒的小紫花，冬天也開。'),
]
CROPS = []
for t in _C:
    CROPS.append(dict(id=t[0], name=t[1], cat=t[2], seasons=t[3], days=t[4], regrow=t[5], price=t[6],
                      seed_price=t[7], arch=t[8], color=t[9], color2=t[10], desc=t[11],
                      tree=t[8].startswith('tree')))

# ------------------------------------------------------------------ 魚 (22 種)
# id, 名, 水域(lake/sea/river), 季節(None=全年), 時段, 價, 稀有度1-5, 體型, 主色, 副色, 圖案, 說明
_F = [
    ('carp', '鯉魚', 'lake', None, None, 70, 1, 'oval', '#c8a050', '#8a6a30', 'scales', '湖裡最常見的魚。'),
    ('crucian', '鯽魚', 'lake', None, None, 50, 1, 'oval', '#9aa8a0', '#6a7870', 'plain', '小而靈活的淡水魚。'),
    ('goldfish', '金魚', 'lake', [0, 1], None, 120, 2, 'fancy', '#ff8a2a', '#ffd04a', 'plain', '有著飄逸尾鰭的小金魚。'),
    ('bass', '鱸魚', 'lake', [1, 2], None, 100, 2, 'long', '#7a9a6a', '#4a6a44', 'stripe', '凶猛又美味的魚。'),
    ('catfish', '鯰魚', 'lake', None, 'night', 130, 3, 'long', '#6a6a72', '#44444c', 'whisker', '夜裡才會出沒的鬍鬚魚。'),
    ('trout', '鱒魚', 'lake', [0, 2], None, 110, 2, 'long', '#a8c0a0', '#e86a8a', 'spots', '身上有漂亮的粉紅色斑點。'),
    ('grasscarp', '草魚', 'lake', [1, 2], None, 90, 1, 'long', '#88a070', '#586a48', 'scales', '體型細長的淡水魚。'),
    ('loach', '泥鰍', 'lake', [0, 1], None, 60, 1, 'eel', '#a08a5a', '#6a5a38', 'plain', '滑溜溜的小泥鰍。'),
    ('koi', '錦鯉', 'lake', [0, 1, 2], 'day', 180, 3, 'oval', '#f6f2ea', '#e8502a', 'patch', '紅白相間，象徵好運。'),
    ('eel', '鰻魚', 'lake', [2, 3], 'night', 160, 3, 'eel', '#4a4a3a', '#8a8a6a', 'plain', '細長滑溜，秋冬夜晚才釣得到。'),
    ('seabream', '鯛魚', 'sea', None, None, 110, 2, 'tall', '#f08a8a', '#c85a6a', 'plain', '粉紅色的喜慶魚類。'),
    ('salmon', '鮭魚', 'sea', [2, 3], None, 150, 2, 'long', '#e89a8a', '#8a9aa8', 'plain', '秋冬洄游，肉質鮮橘。'),
    ('tuna', '鮪魚', 'sea', [1], None, 200, 3, 'torpedo', '#4a6a9a', '#c8d0d8', 'plain', '夏天出沒的大型魚。'),
    ('mackerel', '鯖魚', 'sea', None, None, 80, 1, 'torpedo', '#4a8a9a', '#d8e4e8', 'wave', '背上有波浪紋路。'),
    ('flounder', '比目魚', 'sea', [0, 3], None, 120, 2, 'flat', '#b09870', '#6a583a', 'spots', '兩隻眼睛長在同一邊。'),
    ('sardine', '沙丁魚', 'sea', None, None, 40, 1, 'small', '#a8b8c8', '#6a7a8a', 'plain', '成群結隊的小魚。'),
    ('pufferfish', '河豚', 'sea', [1], None, 190, 3, 'round', '#e8d890', '#8a7a48', 'spots', '被嚇到會鼓成圓球。'),
    ('bonito', '鰹魚', 'sea', [1, 2], None, 100, 2, 'torpedo', '#5a7aa8', '#d0d8e0', 'stripe', '壯碩有力的魚。'),
    ('squid', '烏賊', 'sea', None, 'night', 140, 3, 'squid', '#f0c8c8', '#c88a9a', 'plain', '夜晚才會浮上來的軟體動物。'),
    ('goldenkoi', '黃金錦鯉', 'lake', None, 'rain', 600, 5, 'oval', '#ffd23a', '#fff0a0', 'scales', '傳說中的稀有魚，只在雨天現身。'),
    ('moonfish', '月光魚', 'sea', None, 'night', 700, 5, 'tall', '#c8d8ff', '#ffffff', 'glow', '夜晚散發淡淡藍光的稀有魚。'),
    ('rainbowfish', '彩虹魚', 'secret', None, None, 800, 5, 'long', '#ff7aa8', '#7ad0ff', 'rainbow', '只棲息在神秘區域的七彩魚。'),
]
FISH = [dict(id=t[0], name=t[1], water=t[2], seasons=t[3], time=t[4], price=t[5], rarity=t[6], body=t[7],
             color=t[8], color2=t[9], pattern=t[10], desc=t[11]) for t in _F]

# ------------------------------------------------------------------ 動物
ANIMALS = {
    'chicken': dict(name='雞', price=400, product='egg', every=1, home='coop', variants=['white', 'brown', 'black'], sound='chicken',
                    desc='每天下一顆蛋。', zone='coop'),
    'duck': dict(name='鴨子', price=600, product='duck_egg', every=1, home='pond', variants=['yellow', 'white'], sound='duck',
                 desc='愛游泳，每天下一顆鴨蛋。', zone='pond'),
    'cow': dict(name='乳牛', price=1500, product='milk', every=1, home='barn', variants=['bw', 'brown'], sound='cow',
                desc='每天可以擠牛奶。', zone='barn'),
    'goat': dict(name='山羊', price=1200, product='goat_milk', every=1, home='barn', variants=['white', 'brown', 'gray'], sound='goat',
                 desc='每天可以擠山羊奶。', zone='barn'),
    'sheep': dict(name='綿羊', price=1000, product='wool', every=3, home='sheep', variants=['white', 'gray'], sound='sheep',
                  desc='每三天可以剪一次羊毛（需要鐮刀）。', zone='sheep'),
    'rabbit': dict(name='兔子', price=500, product='rabbit_fur', every=5, home='sheep', variants=['white', 'brown', 'gray'], sound='rabbit',
                   desc='親密度高時會留下柔軟的兔毛。', zone='sheep'),
}
PETS = {
    'cat': dict(name='貓', variants=['orange', 'gray', 'tuxedo'], vname=['橘貓', '灰貓', '賓士貓']),
    'dog': dict(name='狗', variants=['golden', 'brown', 'black'], vname=['黃金犬', '花斑犬', '黑犬']),
}

# ------------------------------------------------------------------ 物品
ITEMS = []


def item(id, name, cat, price, desc, color='#c8a070', use='none', **kw):
    d = dict(id=id, name=name, cat=cat, price=price, desc=desc, color=color, use=use, stack=99)
    d.update(kw)
    ITEMS.append(d)


for c in CROPS:
    if c['tree']:
        item('seed_' + c['id'], c['name'] + '樹苗', 'seed', c['seed_price'], f"種下後約 {c['days']} 天長成，之後每季都能結出{c['name']}。", c['color'], 'plant', crop=c['id'])
    else:
        item('seed_' + c['id'], c['name'] + '種子', 'seed', c['seed_price'], f"{c['name']}的種子。需要 {c['days']} 天成熟。", c['color'], 'plant', crop=c['id'])
for c in CROPS:
    item(c['id'], c['name'], c['cat'] if c['cat'] != 'crop' else 'crop', c['price'], c['desc'], c['color'], 'eat', energy=15)

for (i, n, p, d, col) in [
    ('egg', '雞蛋', 60, '新鮮的雞蛋。', '#f4e4c8'), ('duck_egg', '鴨蛋', 90, '個頭較大的鴨蛋。', '#d8ecd8'),
    ('milk', '牛奶', 120, '香濃的鮮奶。', '#f8fafc'), ('goat_milk', '山羊奶', 140, '味道清爽的山羊奶。', '#f2f6f0'),
    ('wool', '羊毛', 150, '蓬鬆柔軟的羊毛。', '#f4f0e8'), ('rabbit_fur', '兔毛', 110, '又軟又暖的兔毛。', '#e8e0d4')]:
    item(i, n, 'animal', p, d, col, 'eat' if i in ('egg', 'duck_egg', 'milk', 'goat_milk') else 'none', energy=10)

for (i, n, p, d, col) in [
    ('wood', '木材', 10, '蓋東西、修路都需要的木頭。', '#a8743c'), ('stone', '石頭', 8, '堅硬的石塊。', '#9a9aa4'),
    ('coal', '煤炭', 25, '黑亮的煤炭。', '#3a3a44'), ('copper_ore', '銅礦', 40, '帶著綠鏽的銅礦。', '#c87a4a'),
    ('iron_ore', '鐵礦', 70, '可以打造工具的鐵礦。', '#8a8aa0'), ('silver_ore', '銀礦', 120, '銀光閃閃的礦石。', '#d0d8e4'),
    ('gold_ore', '金礦', 220, '珍貴的金礦。', '#f6c83a'), ('crystal', '水晶', 300, '洞穴深處閃耀的水晶。', '#9ad8ff'),
    ('flour', '麵粉', 30, '烘焙必備的麵粉。', '#f4efe2'), ('sugar', '砂糖', 30, '甜滋滋的砂糖。', '#fcfcfc'),
    ('feed', '動物飼料', 10, '給動物吃的飼料。', '#d8b060'), ('driftwood', '漂流木', 15, '海浪沖上岸的木頭。', '#b8a080')]:
    item(i, n, 'material', p, d, col)

FORAGE = [
    ('mushroom_wild', '野蘑菇', 45, '森林裡常見的紅傘蘑菇。', '#d8402e'), ('mushroom_shiitake', '香菇', 70, '香氣濃郁的香菇。', '#8a5a3a'),
    ('mushroom_porcini', '牛肝菌', 90, '肉質厚實的牛肝菌。', '#c89a5a'), ('mushroom_morel', '羊肚菌', 140, '珍貴稀少的羊肚菌。', '#a08a62'),
    ('wf_dandelion', '蒲公英', 25, '輕輕一吹就會飛走。', '#ffe34a'), ('wf_cosmos', '波斯菊', 35, '粉色的野生花朵。', '#ff8ab8'),
    ('wf_bluebell', '藍鈴花', 40, '森林深處的小藍花。', '#6a7ae8'), ('wf_poppy', '罌粟花', 45, '紅豔豔的野花。', '#f0402e'),
    ('herb_mint', '薄荷', 30, '清涼的香草。', '#5ad07a'), ('herb_rosemary', '迷迭香', 40, '氣味濃烈的香草。', '#4a8a6a'),
    ('herb_mugwort', '艾草', 35, '有淡淡草藥香。', '#6a9a5a'),
    ('wild_berry', '野莓', 30, '酸酸甜甜的野生莓果。', '#c8284a'), ('chestnut', '栗子', 50, '秋天掉落的栗子。', '#8a5a2a'),
    ('shell_conch', '海螺', 60, '貝殼裡有海的聲音。', '#f0c8a0'), ('shell_scallop', '扇貝', 70, '漂亮的扇形貝殼。', '#f8b8c0'),
    ('shell_starfish', '海星', 90, '五芒星形狀的海星。', '#f08a4a'), ('shell_coral', '珊瑚', 120, '紅色的珊瑚枝。', '#f0506a'),
]
for (i, n, p, d, col) in FORAGE:
    item(i, n, 'forage', p, d, col, 'eat' if i.startswith(('mushroom', 'herb', 'wild_berry', 'chestnut')) else 'none', energy=8)

COLLECT = [
    ('ancient_coin', '古錢幣', 250, '不知道是哪個年代的銅錢。', '#d0a040'), ('fossil', '化石', 300, '史前生物的痕跡。', '#a89880'),
    ('amber', '琥珀', 400, '裡面封存著小昆蟲。', '#f0a020'), ('old_pottery', '古陶罐', 350, '有精美花紋的古陶罐。', '#c8683a'),
    ('jade', '玉佩', 500, '溫潤的玉佩。', '#6ad0a0'), ('pearl', '珍珠', 450, '海裡孕育的珍珠。', '#fcf4f8'),
    ('music_box', '八音盒', 600, '轉動發條就會響起旋律。', '#e8a8c8'), ('golden_acorn', '黃金橡實', 800, '傳說中的黃金橡實。', '#ffd23a'),
    ('star_fragment', '星之碎片', 900, '從夜空落下的碎片。', '#ffe88a'), ('ancient_map', '古地圖', 700, '畫著神秘地點的地圖。', '#d8c090'),
]
for (i, n, p, d, col) in COLLECT:
    item(i, n, 'collectible', p, d, col)

for f in FISH:
    item('fish_' + f['id'], f['name'], 'fish', f['price'], f['desc'], f['color'], 'eat', energy=12, fish=f['id'])

# 料理
RECIPES = [
    ('salad_veg', '蔬菜沙拉', [('carrot', 1), ('cabbage', 1), ('tomato', 1)], 220, 50, '清爽健康的蔬菜沙拉。', '#7ad07a'),
    ('salad_fruit', '水果沙拉', [('strawberry', 1), ('apple', 1), ('orange', 1)], 300, 55, '五彩繽紛的水果沙拉。', '#ff8a6a'),
    ('cake_strawberry', '草莓蛋糕', [('strawberry', 2), ('egg', 1), ('flour', 1), ('sugar', 1)], 480, 80, '鬆軟綿密的草莓蛋糕。', '#ffb0c0'),
    ('soup_pumpkin', '南瓜湯', [('pumpkin', 1), ('milk', 1)], 330, 60, '暖呼呼的南瓜濃湯。', '#f5a020'),
    ('bread', '麵包', [('flour', 2), ('egg', 1)], 160, 40, '剛出爐的香噴噴麵包。', '#d8a050'),
    ('soup_mushroom', '蘑菇湯', [('mushroom_wild', 1), ('mushroom_shiitake', 1), ('milk', 1)], 360, 65, '鮮美的蘑菇濃湯。', '#c8a880'),
    ('cheese', '起司', [('milk', 2)], 260, 45, '濃郁的手工起司。', '#ffd24a'),
    ('stirfry', '炒蔬菜', [('eggplant', 1), ('onion', 1), ('chili', 1)], 280, 55, '香辣下飯的炒蔬菜。', '#c8582a'),
    ('pie_fruit', '水果派', [('flour', 1), ('sugar', 1), ('apple', 1), ('blueberry', 1)], 420, 75, '酥脆的水果派。', '#d89a4a'),
    ('pudding_milk', '牛奶布丁', [('milk', 1), ('egg', 2), ('sugar', 1)], 310, 60, '滑嫩香甜的牛奶布丁。', '#ffe8a0'),
]
for (i, n, ing, p, en, d, col) in RECIPES:
    item(i, n, 'food', p, d, col, 'eat', energy=en)

item('letter', '神秘的信', 'quest', 0, '信封上沒有寄件人，只畫著一朵奇怪的花。', '#f4ecd8')
item('rusty_key', '生鏽的老鑰匙', 'quest', 0, '據說能打開祕密花園的大門。', '#a8784a')
item('glow_seed', '發光種子', 'quest', 0, '在秘密花園裡發現的發光種子。', '#9affc8')

# 工具
TOOLS = [('hoe', '鋤頭', '翻土用。升級後一次可耕多格。'), ('can', '水壺', '澆水用。升級後容量更大、範圍更廣。'),
         ('axe', '斧頭', '砍樹與清除木樁。升級後更省力。'), ('pickaxe', '鐵鎬', '敲碎石頭與挖礦。升級後更省力。'),
         ('sickle', '鐮刀', '割草、剪羊毛與收成。升級後範圍更廣。'), ('rod', '魚竿', '釣魚用。升級後更容易上鉤。')]
TOOL_LEVELS = ['基本', '銅製', '鋼製', '黃金']
TOOL_PRICES = [0, 1500, 4000, 10000]
for (i, n, d) in TOOLS:
    item('tool_' + i, n, 'tool', 0, d, '#b0b8c4', 'tool', tool=i, stack=1)

# ------------------------------------------------------------------ 家具與裝飾 (id,名,尺寸w,h,價,安裝方式,說明)
FURN = [
    ('bed_single', '單人床', 2, 2, 600, 'floor', '舒適的單人床，睡覺進入下一天。'),
    ('bed_double', '雙人床', 3, 2, 1200, 'floor', '寬敞的雙人床。'),
    ('sofa', '沙發', 3, 1, 900, 'floor', '軟綿綿的三人沙發。'),
    ('table_coffee', '茶几', 2, 1, 350, 'floor', '擺放茶點的小茶几。'),
    ('table_dining', '餐桌', 2, 2, 700, 'floor', '一家人圍坐的餐桌。'),
    ('chair', '椅子', 1, 1, 150, 'floor', '簡單的木椅。'),
    ('wardrobe', '衣櫃', 2, 1, 800, 'floor', '收納衣物的大衣櫃。'),
    ('bookshelf', '書架', 2, 1, 650, 'floor', '擺滿書籍的書架。'),
    ('tv', '電視', 2, 1, 1100, 'floor', '放在電視櫃上的電視。'),
    ('kitchen', '廚房', 3, 1, 1500, 'floor', '有爐灶與流理台，可以料理。'),
    ('fridge', '冰箱', 1, 1, 1000, 'floor', '冰涼的冰箱。'),
    ('rug_round', '圓形地毯', 2, 2, 300, 'rug', '圓圓的可愛地毯。'),
    ('rug_red', '紅色地毯', 3, 2, 450, 'rug', '花紋典雅的紅地毯。'),
    ('curtain', '窗簾', 1, 1, 200, 'wall', '掛在窗邊的窗簾。'),
    ('lamp_wall', '壁燈', 1, 1, 250, 'wall', '溫暖的壁燈，晚上會發光。'),
    ('vase', '花瓶', 1, 1, 180, 'floor', '插著小花的花瓶。'),
    ('painting', '裝飾畫', 1, 1, 400, 'wall', '風景畫，為牆面增添色彩。'),
    ('chest', '儲物箱', 1, 1, 300, 'floor', '可以存放 24 種物品。'),
]
OUTDOOR = [
    ('flowerbed', '花圃', 2, 1, 250, 'out', '種滿花的小花圃。'),
    ('streetlamp', '路燈', 1, 1, 400, 'out', '夜晚會亮起的路燈。'),
    ('fence_wood', '木製圍欄', 1, 1, 30, 'out', '自動連接的木圍欄。'),
    ('stone_path', '石頭小路', 1, 1, 20, 'tile', '鋪上石頭小路。'),
    ('fountain', '噴水池', 3, 3, 3000, 'out', '清涼的噴水池。'),
    ('swing', '鞦韆', 3, 2, 1200, 'out', '孩子們最愛的鞦韆。'),
    ('bench', '長椅', 2, 1, 350, 'out', '可以坐著曬太陽的長椅。'),
    ('mailbox', '信箱', 1, 1, 200, 'out', '紅色的信箱。'),
    ('birdhouse', '鳥屋', 1, 1, 280, 'out', '吸引小鳥的鳥屋。'),
    ('flowerpot', '花盆', 1, 1, 120, 'out', '陶製花盆。'),
    ('deco_tree', '裝飾樹', 2, 2, 800, 'out', '修剪得漂亮的裝飾樹。'),
    ('outdoor_set', '戶外桌椅', 2, 2, 900, 'out', '喝下午茶的戶外桌椅。'),
    ('scarecrow', '稻草人', 1, 1, 500, 'out', '守護農田的稻草人。'),
    ('haybale', '乾草堆', 1, 1, 150, 'out', '金黃色的乾草堆。'),
]
WALLPAPERS = [('cream', '奶油條紋壁紙', 200), ('floral', '粉紅花卉壁紙', 280), ('blue', '天藍星點壁紙', 280),
              ('wood', '原木壁板', 320), ('mint', '薄荷格紋壁紙', 280), ('brick', '紅磚牆面', 360)]
FLOORS = [('oak', '橡木地板', 200), ('walnut', '胡桃木地板', 280), ('light', '淺色寬板地板', 260),
          ('tile', '棋盤格磁磚', 300), ('pine', '松木拼板地板', 220), ('dark', '深色復古地板', 320)]
FURN_DEF = {}
for (i, n, w, h, p, mode, d) in FURN:
    item('f_' + i, n, 'furniture', p, d, '#c8a070', 'place', furn=i, w=w, h=h, mode=mode, stack=99)
    FURN_DEF[i] = dict(name=n, w=w, h=h, mode=mode, price=p, indoor=True)
for (i, n, w, h, p, mode, d) in OUTDOOR:
    item('f_' + i, n, 'decor', p, d, '#98c878', 'place', furn=i, w=w, h=h, mode=mode, stack=99)
    FURN_DEF[i] = dict(name=n, w=w, h=h, mode=mode, price=p, indoor=False)
for idx, (k, n, p) in enumerate(WALLPAPERS):
    item('wp_' + k, n, 'furniture', p, '更換室內牆壁。', '#f0d8b0', 'wallpaper', idx=idx)
for idx, (k, n, p) in enumerate(FLOORS):
    item('fl_' + k, n, 'furniture', p, '更換室內地板。', '#c8935c', 'floor', idx=idx)
item('upg_pass', '農地擴建證明', 'quest', 0, '', '#f0d8b0')

# ------------------------------------------------------------------ 房屋 / 農場
HOUSE_TIERS = [
    dict(id='cabin', name='木製小屋', iw=10, ih=8, price=0),
    dict(id='country', name='鄉村住宅', iw=12, ih=9, price=6000),
    dict(id='modern', name='現代住宅', iw=14, ih=10, price=15000),
    dict(id='manor', name='大型農場住宅', iw=16, ih=11, price=35000),
]
HOUSE_EXPAND_PRICE = [2500, 5000]      # 每次 +2 寬 +1 高，最多 2 次
FARM_LEVELS = [  # (x0,y0,x1,y1, price)
    (56, 46, 67, 53, 0), (52, 44, 71, 55, 3000), (48, 42, 75, 60, 8000),
]
BARN_CAP = {'coop': [4, 8, 12], 'barn': [3, 6, 9], 'sheep': [4, 8, 12], 'pond': [4, 6, 8]}
BARN_PRICE = [0, 2000, 5000]

# ------------------------------------------------------------------ 世界地圖 (格子座標)
WORLD = dict(
    size=[128, 96],
    start=[63, 42],
    regions={
        'farm': dict(name='玩家農場', rect=[44, 30, 86, 66]),
        'pasture': dict(name='動物牧場', rect=[88, 42, 122, 74]),
        'forest': dict(name='森林', rect=[3, 28, 43, 74]),
        'village': dict(name='村莊', rect=[45, 2, 95, 28]),
        'lake': dict(name='湖泊', rect=[3, 2, 44, 27]),
        'mountain': dict(name='山區', rect=[96, 2, 126, 41]),
        'beach': dict(name='海邊', rect=[44, 70, 126, 94]),
        'secret': dict(name='秘密花園', rect=[3, 76, 38, 94]),
    },
    # 區域解鎖：空字串=一開始就開放
    unlocks={'mountain': 'q_mountain_road', 'beach': 'q_beach_invite', 'secret': 'q_secret_key'},
    buildings=[
        # id, 類型, 底部腳印 x0,y0,x1,y1, 門格, 內部場景
        dict(id='seed_shop', style='seed_shop', foot=[50, 7, 55, 9], door=[52, 9], interior='shop_seed', name='小梅花店'),
        dict(id='animal_shop', style='animal_shop', foot=[58, 7, 64, 9], door=[61, 9], interior='shop_animal', name='老王牧場商店'),
        dict(id='furniture_shop', style='furniture_shop', foot=[79, 7, 84, 9], door=[81, 9], interior='shop_furniture', name='阿福木工坊'),
        dict(id='tool_shop', style='tool_shop', foot=[87, 7, 92, 9], door=[89, 9], interior='shop_tool', name='鐵叔鐵匠鋪'),
        dict(id='restaurant', style='restaurant', foot=[58, 20, 64, 22], door=[61, 22], interior='restaurant', name='莎莎餐廳'),
        dict(id='town_hall', style='town_hall', foot=[80, 20, 85, 22], door=[82, 22], interior='home_grandma', name='村長家'),
        dict(id='home_hua', style='house_pink', foot=[50, 20, 54, 22], door=[52, 22], interior='home_hua', name='小花的家'),
        dict(id='home_hai', style='fisher_hut', foot=[37, 8, 41, 10], door=[39, 10], interior='home_hai', name='阿海的小屋'),
        dict(id='home_eileen', style='greenhouse', foot=[46, 33, 50, 35], door=[48, 35], interior='home_eileen', name='艾琳的溫室'),
        dict(id='farmhouse', style='house', foot=[60, 36, 66, 40], door=[63, 40], interior='house', name='我的家'),
        dict(id='coop', style='coop', foot=[91, 47, 95, 49], door=None, interior=None, name='雞舍'),
        dict(id='barn', style='barn', foot=[99, 46, 105, 49], door=None, interior=None, name='牛棚'),
        dict(id='sheep_shed', style='sheep_shed', foot=[97, 62, 102, 64], door=None, interior=None, name='羊圈'),
        dict(id='hutch', style='hutch', foot=[109, 48, 111, 49], door=None, interior=None, name='兔舍'),
        dict(id='duck_house', style='duck_house', foot=[115, 56, 116, 57], door=None, interior=None, name='鴨屋'),
        dict(id='cave', style='cave', foot=[110, 8, 114, 10], door=[112, 10], interior='cave', name='礦坑入口'),
        dict(id='hut_abandoned', style='hut_ruin', foot=[16, 82, 20, 84], door=None, interior=None, name='廢棄小屋'),
    ],
    zones={   # 動物活動區 (格子矩形)
        'coop': [89, 51, 98, 56], 'barn': [99, 51, 108, 57], 'sheep': [94, 60, 105, 69], 'pond': [108, 58, 117, 66],
        'rabbit': [108, 51, 114, 56],
    },
    pond=[109, 59, 116, 65],
    stalls={  # 飼料槽與飲水槽位置
        'coop': dict(feed=[91, 54], water=[96, 54]), 'barn': dict(feed=[101, 55], water=[106, 55]),
        'sheep': dict(feed=[96, 66], water=[103, 66]), 'pond': dict(feed=[110, 57], water=[115, 57]),
    },
    spots=dict(plaza=[70, 14], board=[68, 11], fountain=[70, 15], well=[75, 40], chest=[58, 42], dock=[33, 14],
               pier=[70, 82], lake_c=[19, 13], well2=[74, 24]),
)

# ------------------------------------------------------------------ NPC
# 行程：(開始小時, 地點, x, y)；地點='w' 戶外 或 室內場景 id
NPCS = [
    dict(id='mei', name='小梅', title='種子店老闆', sprite='mei', personality='開朗、愛花、總是笑咪咪',
         home='home_hua', shop='shop_seed',
         sched=[(0, 'home_hua', 4, 4), (8, 'shop_seed', 5, 3), (17, 'w', 73, 16), (19, 'home_hua', 4, 4)],
         loves=['rose', 'cake_strawberry', 'strawberry', 'tulip'], likes=['daisy', 'lily', 'salad_fruit', 'wf_cosmos'], hates=['coal', 'stone'],
         lines=dict(
             low=['歡迎光臨！今天想種點什麼呢？', '種子的品質我可以保證喔！', '土要翻得鬆鬆的，作物才會長得好。'],
             mid=['你又來啦！我今天特別幫你留了好種子。', '看到你的農場越來越漂亮，我也好開心。', '如果有煩惱的話，可以跟我聊聊喔。'],
             high=['你是我最好的朋友！這份心意請收下。', '有你在村子裡，每天都很熱鬧呢。']),
         quests=['q_first_steps', 'q_spring_flower']),
    dict(id='wang', name='老王', title='動物商店老闆', sprite='wang', personality='外冷內熱、疼愛動物',
         home='home_grandma', shop='shop_animal',
         sched=[(0, 'home_grandma', 3, 4), (8, 'shop_animal', 5, 3), (18, 'w', 66, 17), (20, 'home_grandma', 3, 4)],
         loves=['milk', 'cheese', 'egg', 'duck_egg'], likes=['wool', 'goat_milk', 'bread', 'carrot'], hates=['fish_squid'],
         lines=dict(
             low=['嗯？要買動物嗎？先說好，要好好對待牠們。', '動物不會說話，但牠們什麼都知道。'],
             mid=['你照顧得不錯嘛，牠們看起來很健康。', '每天摸摸牠們，親密度才會提高。'],
             high=['你比我年輕時還會養動物，了不起！', '來，這個給你，算是我的一點心意。']),
         quests=['q_chicken_dream', 'q_cow_care', 'q_animal_love']),
    dict(id='fu', name='阿福', title='木工坊師傅', sprite='fu', personality='愛說笑、手藝精湛',
         home='home_hua', shop='shop_furniture',
         sched=[(0, 'home_hua', 3, 5), (9, 'shop_furniture', 5, 3), (18, 'w', 77, 13), (20, 'home_hua', 3, 5)],
         loves=['wood', 'bread', 'soup_mushroom'], likes=['stirfry', 'pie_fruit', 'stone'], hates=['wf_dandelion'],
         lines=dict(
             low=['歡迎來到木工坊，家具通通是我親手做的！', '想把家裡佈置得漂亮嗎？找我就對了。'],
             mid=['你的小屋越來越有味道囉！', '放家具要留走道喔，不然自己都擠不進去。'],
             high=['你的品味真好，下次我設計新款先給你看！']),
         quests=['q_gather_wood', 'q_build_first', 'q_garden_party']),
    dict(id='tie', name='鐵叔', title='鐵匠', sprite='tie', personality='沉默寡言、很可靠',
         home='home_grandma', shop='shop_tool',
         sched=[(0, 'home_grandma', 4, 5), (8, 'shop_tool', 5, 3), (19, 'w', 88, 12), (21, 'home_grandma', 4, 5)],
         loves=['copper_ore', 'iron_ore', 'gold_ore', 'crystal'], likes=['coal', 'silver_ore', 'stirfry'], hates=['salad_fruit'],
         lines=dict(
             low=['……工具要升級就說一聲。', '好工具，用一輩子。'],
             mid=['你最近常去山上？礦石帶來我看看。', '工具要保養，別讓它生鏽。'],
             high=['你是個好顧客，也是個好朋友。']),
         quests=['q_miner', 'q_tool_upgrade']),
    dict(id='sasa', name='莎莎', title='餐廳主廚', sprite='sasa', personality='熱情、美食狂',
         home='home_hua', shop='restaurant',
         sched=[(0, 'home_hua', 5, 5), (10, 'restaurant', 5, 3), (21, 'home_hua', 5, 5)],
         loves=['cake_strawberry', 'pie_fruit', 'pudding_milk', 'mushroom_morel'], likes=['salad_veg', 'cheese', 'strawberry', 'herb_rosemary'], hates=['stone'],
         lines=dict(
             low=['歡迎來到莎莎餐廳！今天的特餐很棒喔。', '好料理從好食材開始！'],
             mid=['你的食材品質真好，我都想跟你訂貨了。', '想學新的食譜嗎？多做幾道菜就會有靈感。'],
             high=['你做的料理比我的還好吃！下次一起研究新菜色吧。']),
         quests=['q_first_cook', 'q_salad_order', 'q_winter_warm']),
    dict(id='hai', name='阿海', title='漁夫', sprite='hai', personality='豪爽、愛吹牛',
         home='home_hai', shop=None,
         sched=[(0, 'home_hai', 4, 4), (7, 'w', 32, 15), (17, 'w', 70, 17), (20, 'home_hai', 4, 4)],
         loves=['fish_koi', 'fish_tuna', 'fish_salmon'], likes=['fish_carp', 'fish_bass', 'soup_mushroom'], hates=['wf_dandelion'],
         lines=dict(
             low=['嘿，年輕人，想釣魚嗎？湖邊的碼頭最適合了。', '我釣過這麼大的魚，真的！'],
             mid=['釣魚要有耐心，看到浮標下沉再拉竿。', '雨天出現的魚特別稀有喔。'],
             high=['你比我還會釣！這片海就交給你了。']),
         quests=['q_fishing_first', 'q_beach_invite', 'q_fish_5']),
    dict(id='grandma', name='村長奶奶', title='村長', sprite='grandma', personality='和藹、見多識廣',
         home='home_grandma', shop=None,
         sched=[(0, 'home_grandma', 5, 3), (9, 'w', 68, 13), (17, 'w', 78, 21), (19, 'home_grandma', 5, 3)],
         loves=['soup_pumpkin', 'jade', 'lavender', 'bread'], likes=['violet', 'cheese', 'wf_bluebell'], hates=['coal'],
         lines=dict(
             low=['歡迎來到我們的村子。有任何問題都可以來找我。', '公佈欄上有許多村民的委託。'],
             mid=['你已經是村子的一份子了。', '山區和海邊的路都需要大家一起修復呢。'],
             high=['我有個秘密想告訴你……關於一座被遺忘的花園。']),
         quests=['q_meet', 'q_mountain_road', 'q_secret_key', 'q_rich_farmer']),
    dict(id='hua', name='小花', title='採集小幫手', sprite='hua', personality='活潑、好奇心旺盛',
         home='home_hua', shop=None,
         sched=[(0, 'home_hua', 6, 6), (9, 'w', 58, 25), (13, 'w', 66, 17), (17, 'w', 74, 14), (19, 'home_hua', 6, 6)],
         loves=['wild_berry', 'wf_cosmos', 'cake_strawberry', 'shell_conch'], likes=['mushroom_wild', 'wf_dandelion', 'bread', 'amber'], hates=['coal'],
         lines=dict(
             low=['你好！你是新來的農夫嗎？我叫小花！', '森林裡有好多好玩的東西喔！'],
             mid=['我今天在森林找到好多蘑菇！', '海邊有很漂亮的貝殼，你有去過嗎？'],
             high=['我們是最好的朋友對不對？']),
         quests=['q_forest_walk', 'q_mushroom_hunt']),
    dict(id='eileen', name='艾琳', title='植物學家', sprite='eileen', personality='溫柔、安靜、愛研究',
         home='home_eileen', shop=None,
         sched=[(0, 'home_eileen', 4, 4), (8, 'w', 52, 38), (16, 'w', 56, 26), (19, 'home_eileen', 4, 4)],
         loves=['hydrangea', 'lavender', 'herb_rosemary', 'wf_bluebell'], likes=['rose', 'sunflower', 'herb_mint', 'violet'], hates=['coal', 'stone'],
         lines=dict(
             low=['你好，我正在研究植物的生長條件。', '不同季節要種不同的作物喔。'],
             mid=['你有注意到嗎？下雨天作物會自動澆水。', '花朵也有各自喜歡的季節。'],
             high=['秘密花園裡有種很特別的植物……也許你能找到它。']),
         quests=['q_water_day', 'q_forest_walk']),
]
NPC_GIFT_POINTS = dict(loved=80, liked=45, neutral=20, hated=-40)

# ------------------------------------------------------------------ 任務
def Q(id, title, desc, giver, objs, reward, tag='main', pre=None, minday=1, season=None):
    return dict(id=id, title=title, desc=desc, giver=giver, objectives=objs, reward=reward, tag=tag,
                pre=pre or [], minday=minday, season=season)


def O(kind, target, n, label):
    return dict(kind=kind, target=target, n=n, label=label)


QUESTS = [
    Q('q_meet', '認識鄰居', '去村莊拜訪小梅、老王、阿福與鐵叔，打聲招呼。', 'grandma',
      [O('talk', 'mei', 1, '和小梅說話'), O('talk', 'wang', 1, '和老王說話'), O('talk', 'fu', 1, '和阿福說話'), O('talk', 'tie', 1, '和鐵叔說話')],
      dict(money=300, items=[['seed_tomato', 3]], friend=dict(grandma=40)), '探索'),
    Q('q_first_steps', '第一次耕種', '用鋤頭翻土 5 格，並播下 3 顆種子。', 'mei',
      [O('till', '*', 5, '翻土'), O('plant', '*', 3, '播種')], dict(money=200, items=[['seed_carrot', 5]], friend=dict(mei=30)), '種植'),
    Q('q_water_day', '勤勞澆水', '替作物澆水 10 次。', 'eileen',
      [O('water', '*', 10, '澆水')], dict(money=250, items=[['seed_daisy', 4]], friend=dict(eileen=30)), '種植', pre=['q_first_steps']),
    Q('q_first_harvest', '第一次收成', '收成 3 株作物。', 'mei',
      [O('harvest', '*', 3, '收成作物')], dict(money=300, items=[['seed_potato', 4]]), '收成', pre=['q_first_steps']),
    Q('q_sell_first', '第一桶金', '出售物品累計賺到 300 元。', 'mei',
      [O('earn', '*', 300, '出售賺到的金額')], dict(money=200, items=[['feed', 5]]), '商店交易', pre=['q_first_harvest']),
    Q('q_chicken_dream', '雞舍開張', '向老王買一隻雞，並收集 3 顆雞蛋。', 'wang',
      [O('buy_animal', 'chicken', 1, '購買雞'), O('collect', 'egg', 3, '收集雞蛋')], dict(money=300, items=[['feed', 10]], friend=dict(wang=30)), '動物照顧'),
    Q('q_cow_care', '牛的朋友', '買一頭乳牛，並擠 2 次牛奶。', 'wang',
      [O('buy_animal', 'cow', 1, '購買乳牛'), O('collect', 'milk', 2, '擠牛奶')], dict(money=500, items=[['cheese', 1]]), '動物照顧', pre=['q_chicken_dream']),
    Q('q_animal_love', '溫柔照顧', '餵食動物 5 次、撫摸動物 5 次。', 'wang',
      [O('feed_animal', '*', 5, '餵食動物'), O('pet_animal', '*', 5, '撫摸動物')], dict(money=400, friend=dict(wang=50)), '動物照顧', pre=['q_chicken_dream']),
    Q('q_gather_wood', '蓋房材料', '砍樹收集 10 個木材。', 'fu',
      [O('collect', 'wood', 10, '收集木材')], dict(money=300, items=[['f_chair', 2]], friend=dict(fu=40)), '採集'),
    Q('q_mountain_road', '修復山路', '山路被落石擋住了，交付 15 個木材與 10 塊石頭給村長奶奶。', 'grandma',
      [O('deliver', 'wood', 15, '交付木材'), O('deliver', 'stone', 10, '交付石頭')], dict(money=500, unlock=['mountain'], friend=dict(grandma=60)), '探索', pre=['q_meet']),
    Q('q_fishing_first', '第一次釣魚', '去湖邊的碼頭釣到一條魚。', 'hai',
      [O('fish', '*', 1, '釣到魚')], dict(money=200, friend=dict(hai=40)), '釣魚'),
    Q('q_beach_invite', '海邊的邀請', '阿海想帶你去海邊。先釣 3 條魚證明你的實力！', 'hai',
      [O('fish', '*', 3, '釣到魚')], dict(money=400, unlock=['beach'], friend=dict(hai=60)), '探索', pre=['q_fishing_first']),
    Q('q_fish_5', '釣魚新手', '釣到 5 種不同的魚。', 'hai',
      [O('fish_kinds', '*', 5, '釣到不同種類的魚')], dict(money=500, friend=dict(hai=50)), '釣魚', pre=['q_beach_invite']),
    Q('q_first_cook', '第一次料理', '在家中的廚房做出一道料理。', 'sasa',
      [O('cook', '*', 1, '完成料理')], dict(money=300, items=[['flour', 5], ['sugar', 5]], friend=dict(sasa=40)), '料理'),
    Q('q_salad_order', '餐廳訂單', '做 2 份蔬菜沙拉給莎莎的餐廳。', 'sasa',
      [O('cook', 'salad_veg', 2, '製作蔬菜沙拉')], dict(money=600, friend=dict(sasa=60)), '料理', pre=['q_first_cook']),
    Q('q_build_first', '佈置小屋', '在家中放置 3 件家具。', 'fu',
      [O('place_indoor', '*', 3, '放置家具')], dict(money=400, items=[['f_vase', 1]], friend=dict(fu=40)), '建造'),
    Q('q_garden_party', '戶外花園', '在農場放置 5 件戶外裝飾。', 'fu',
      [O('place_outdoor', '*', 5, '放置戶外裝飾')], dict(money=600, items=[['f_bench', 1]], friend=dict(fu=50)), '建造', pre=['q_build_first']),
    Q('q_spring_flower', '春日花園', '在春天收成 5 朵花。', 'mei',
      [O('harvest_cat', 'flower', 5, '收成花卉')], dict(money=500, items=[['seed_rose', 3]]), '春季', season=0),
    Q('q_spring_veg', '春季蔬菜', '在春天收成 8 株蔬菜。', 'mei',
      [O('harvest_cat', 'crop', 8, '收成蔬菜')], dict(money=500), '春季', season=0),
    Q('q_spring_fish', '春季漁獲', '在春天釣到 3 條魚。', 'hai',
      [O('fish', '*', 3, '釣到魚')], dict(money=400), '春季', season=0),
    Q('q_summer_fruit', '夏日果園', '收成 3 顆西瓜或草莓。', 'mei',
      [O('harvest', 'watermelon', 1, '收成西瓜'), O('harvest', 'strawberry', 2, '收成草莓')], dict(money=600), '夏季', season=1),
    Q('q_autumn_pumpkin', '南瓜季', '收成 3 顆南瓜。', 'mei',
      [O('harvest', 'pumpkin', 3, '收成南瓜')], dict(money=800, items=[['seed_pumpkin', 3]]), '秋季', season=2),
    Q('q_winter_warm', '暖冬料理', '做 2 碗南瓜湯或蘑菇湯。', 'sasa',
      [O('cook', 'soup_pumpkin', 1, '製作南瓜湯'), O('cook', 'soup_mushroom', 1, '製作蘑菇湯')], dict(money=700), '冬季', season=3),
    Q('q_forest_walk', '森林漫步', '在森林採集 10 個物品。', 'hua',
      [O('forage', '*', 10, '採集物品')], dict(money=400, friend=dict(hua=50)), '採集'),
    Q('q_mushroom_hunt', '蘑菇獵人', '採集 5 個蘑菇。', 'hua',
      [O('forage_prefix', 'mushroom', 5, '採集蘑菇')], dict(money=500, items=[['mushroom_morel', 1]], friend=dict(hua=40)), '採集', pre=['q_forest_walk']),
    Q('q_miner', '礦工入門', '到山區挖 5 塊礦石。', 'tie',
      [O('mine_ore', '*', 5, '挖礦石')], dict(money=600, items=[['coal', 5]], friend=dict(tie=40)), '採集', pre=['q_mountain_road']),
    Q('q_tool_upgrade', '工具升級', '向鐵叔升級任一工具。', 'tie',
      [O('upgrade_tool', '*', 1, '升級工具')], dict(money=500, friend=dict(tie=50)), '商店交易'),
    Q('q_secret_key', '祕密花園的鑰匙', '到山區或森林尋找藏起來的老鑰匙（挖掘閃光處），交給村長奶奶。', 'grandma',
      [O('collect', 'rusty_key', 1, '找到老鑰匙')], dict(money=1000, unlock=['secret'], friend=dict(grandma=80)), '探索', pre=['q_mountain_road']),
    Q('q_pet_friend', '毛孩子', '領養一隻寵物。', 'grandma',
      [O('adopt_pet', '*', 1, '領養寵物')], dict(money=300, items=[['feed', 5]]), '動物照顧'),
    Q('q_expand_farm', '擴大農場', '擴建農場一次。', 'grandma',
      [O('expand_farm', '*', 1, '擴建農場')], dict(money=500), '建造'),
    Q('q_rich_farmer', '小有積蓄', '累計賺到 5000 元。', 'grandma',
      [O('earn', '*', 5000, '累計賺到金額')], dict(money=1000, items=[['f_fountain', 1]]), '商店交易', pre=['q_sell_first']),
]
SPRING_QUESTS = [q['id'] for q in QUESTS if q['season'] == 0]

ACHIEVEMENTS = [
    ('a_first_harvest', '第一次收成', '收成任一作物。', 'harvest_total', 1, 100),
    ('a_first_chicken', '第一次養雞', '擁有第一隻雞。', 'own_chicken', 1, 150),
    ('a_first_fish', '第一次釣魚', '釣到第一條魚。', 'fish_total', 1, 100),
    ('a_first_cook', '第一次料理', '完成第一道料理。', 'cook_total', 1, 100),
    ('a_plant_100', '綠手指', '累計種植 100 株植物。', 'plant_total', 100, 800),
    ('a_fish_20', '魚類圖鑑達人', '收集 20 種魚。', 'fish_kinds', 20, 3000),
    ('a_first_house', '建造第一間房屋', '升級或擴建你的房屋。', 'house_build', 1, 500),
    ('a_animals_10', '動物園園長', '同時擁有 10 隻動物。', 'animals_own', 10, 1500),
    ('a_spring_all', '春之使者', '完成全部春季任務。', 'spring_done', 3, 1000),
    ('a_rich', '小富翁', '累計賺到 10000 元。', 'earn_total', 10000, 1000),
    ('a_chef', '料理達人', '累計完成 20 道料理。', 'cook_total', 20, 1200),
    ('a_friend', '好朋友', '與任一村民好感度達 5 顆心。', 'max_hearts', 5, 800),
    ('a_pet', '有毛孩子的人', '領養寵物。', 'pets', 1, 300),
    ('a_all_areas', '探險家', '解鎖所有區域。', 'areas_unlocked', 8, 2000),
    ('a_collector', '收藏家', '收集 8 種收藏品。', 'collectibles', 8, 2500),
    ('a_forager', '採集高手', '累計採集 50 個採集物。', 'forage_total', 50, 600),
    ('a_decorator', '室內設計師', '累計放置 15 件家具。', 'place_total', 15, 700),
    ('a_season', '日子一天天過', '度過 28 天。', 'days', 28, 500),
    ('a_tool', '精良工具', '將任一工具升級到鋼製以上。', 'tool_level', 2, 1500),
    ('a_year', '農場週年', '度過一整年(112 天)。', 'days', 112, 5000),
]

# ------------------------------------------------------------------ 商店
SHOPS = {
    'shop_seed': dict(name='小梅花店', npc='mei', tabs=[
        ('蔬菜種子', [f'seed_{c["id"]}' for c in CROPS if c['cat'] == 'crop' and not c['tree']]),
        ('水果種子', [f'seed_{c["id"]}' for c in CROPS if c['cat'] == 'fruit']),
        ('花卉種子', [f'seed_{c["id"]}' for c in CROPS if c['cat'] == 'flower']),
        ('冬季特選', [f'seed_{c["id"]}' for c in CROPS if 3 in c['seasons']]),
        ('雜貨', ['feed', 'flour', 'sugar']),
    ]),
    'shop_animal': dict(name='老王牧場商店', npc='wang', tabs=[('動物', ['animal:' + k for k in ANIMALS]), ('用品', ['feed']),
                                                                ('寵物', ['pet:cat', 'pet:dog'])]),
    'shop_furniture': dict(name='阿福木工坊', npc='fu', tabs=[
        ('家具', ['f_' + f[0] for f in FURN]),
        ('戶外', ['f_' + f[0] for f in OUTDOOR]),
        ('壁紙', ['wp_' + w[0] for w in WALLPAPERS]),
        ('地板', ['fl_' + w[0] for w in FLOORS]),
    ]),
    'shop_tool': dict(name='鐵叔鐵匠鋪', npc='tie', tabs=[('工具升級', ['upgrade:' + t[0] for t in TOOLS]), ('礦物', ['coal'])]),
    'restaurant': dict(name='莎莎餐廳', npc='sasa', tabs=[('料理', [r[0] for r in RECIPES])]),
}
SELL_CATS = ['crop', 'fruit', 'flower', 'animal', 'forage', 'material', 'fish', 'collectible', 'food']

# ------------------------------------------------------------------ 採集物出現規則
FORAGE_SPAWN = dict(
    forest=[('mushroom_wild', [0, 1, 2]), ('mushroom_shiitake', [0, 2]), ('mushroom_porcini', [2]), ('mushroom_morel', [0]),
            ('wf_dandelion', [0, 1]), ('wf_cosmos', [1, 2]), ('wf_bluebell', [0]), ('wf_poppy', [1]),
            ('herb_mint', [0, 1]), ('herb_rosemary', [1, 2]), ('herb_mugwort', [0, 2, 3]), ('wild_berry', [1, 2]), ('chestnut', [2]),
            ('mushroom_wild', [3]), ('herb_mugwort', [3])],
    beach=[('shell_conch', [0, 1, 2, 3]), ('shell_scallop', [0, 1, 2, 3]), ('shell_starfish', [1, 2]), ('shell_coral', [1]), ('driftwood', [0, 1, 2, 3])],
    secret=[('mushroom_morel', [0, 1, 2, 3]), ('wf_bluebell', [0, 1, 2, 3]), ('herb_rosemary', [0, 1, 2, 3])],
)
HIDDEN_TREASURES = ['ancient_coin', 'fossil', 'amber', 'old_pottery', 'jade', 'pearl', 'music_box', 'golden_acorn', 'star_fragment', 'ancient_map']

if __name__ == '__main__':
    print(len(CROPS), 'crops', len(FISH), 'fish', len(ITEMS), 'items', len(QUESTS), 'quests')
