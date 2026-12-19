"""把 defs.py 輸出成 Godot 讀取的 JSON 資料檔 (data/*)"""
import json, os
import defs

OUT = '../data'


def dump(path, obj):
    os.makedirs(os.path.dirname(f'{OUT}/{path}'), exist_ok=True)
    with open(f'{OUT}/{path}', 'w', encoding='utf-8') as f:
        json.dump(obj, f, ensure_ascii=False, indent=1)


def build():
    dump('items/items.json', defs.ITEMS)
    dump('items/categories.json', defs.CATS)
    dump('crops/crops.json', defs.CROPS)
    dump('crops/fish.json', defs.FISH)
    dump('animals/animals.json', dict(animals=defs.ANIMALS, pets=defs.PETS, cap=defs.BARN_CAP, price=defs.BARN_PRICE))
    dump('recipes/recipes.json', [dict(id=r[0], name=r[1], ingredients=[list(x) for x in r[2]], price=r[3], energy=r[4], desc=r[5]) for r in defs.RECIPES])
    dump('quests/quests.json', defs.QUESTS)
    dump('quests/achievements.json', [dict(id=a[0], name=a[1], desc=a[2], stat=a[3], goal=a[4], reward=a[5]) for a in defs.ACHIEVEMENTS])
    dump('quests/spring_quests.json', defs.SPRING_QUESTS)
    dump('shops/shops.json', defs.SHOPS)
    dump('npc/npcs.json', defs.NPCS)
    dump('npc/gifts.json', defs.NPC_GIFT_POINTS)
    dump('items/furniture.json', dict(defs=defs.FURN_DEF, wallpapers=defs.WALLPAPERS, floors=defs.FLOORS))
    dump('world.json', dict(world=defs.WORLD, house_tiers=defs.HOUSE_TIERS, house_expand=defs.HOUSE_EXPAND_PRICE,
                            farm_levels=defs.FARM_LEVELS, forage=defs.FORAGE_SPAWN, treasures=defs.HIDDEN_TREASURES,
                            tools=[dict(id=t[0], name=t[1], desc=t[2]) for t in defs.TOOLS], tool_levels=defs.TOOL_LEVELS,
                            tool_prices=defs.TOOL_PRICES, season_names=defs.SEASON_NAMES, sell_cats=defs.SELL_CATS))


if __name__ == '__main__':
    build()
    print('data ok')
