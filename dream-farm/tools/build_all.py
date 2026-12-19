"""一鍵重新生成全部美術 / 音效 / 資料。用法：python3 build_all.py"""
import subprocess, os, glob, sys
import gen_tiles, gen_character, gen_animals, gen_plants, gen_items, gen_buildings, gen_ui, gen_audio, gen_data

gen_tiles.build('../assets/tilesets')
gen_character.build('../assets/characters')
gen_animals.build('../assets/animals')
gen_plants.build_crops('../assets/crops')
gen_plants.build_world_art('../assets/trees', '../assets/objects')
gen_items.build('../assets/icons', '../assets/ui/icons')
gen_buildings.build('../assets/buildings', '../assets/furniture', '../assets/objects', '../assets/icons')
gen_ui.build('../assets/ui')
gen_audio.build('../assets/audio')
gen_data.build()
# 配樂與環境音轉 OGG 以縮小體積
for f in glob.glob('../assets/audio/bgm_*.wav') + glob.glob('../assets/audio/amb_*.wav'):
    o = f[:-4] + '.ogg'
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f, '-c:a', 'libvorbis', '-q:a', '3', o], check=True)
    os.remove(f)
print('全部素材與資料已重新生成')
