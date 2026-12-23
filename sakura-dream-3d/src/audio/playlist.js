export const LOOP_MODES = ['all', 'one', 'off'];

/** 回傳下一首的 id。step 為 1（下一首）或 -1（上一首）。 */
export function stepTrack(ids, current, step, { shuffle = false, history = [], random = Math.random } = {}) {
  if (shuffle) {
    if (step < 0 && history.length) return history[history.length - 1];
    const others = ids.filter((id) => id !== current);
    return others.length ? others[Math.floor(random() * others.length)] : current;
  }
  const i = ids.indexOf(current);
  return ids[(i + step + ids.length) % ids.length];
}

/** 曲目自然播完後要做什麼；回傳 null 代表停止。 */
export function afterEnd(ids, current, loop, opts = {}) {
  if (loop === 'one') return current;
  if (loop === 'off' && !opts.shuffle && ids.indexOf(current) === ids.length - 1) return null;
  if (loop === 'off' && opts.shuffle && (opts.history?.length ?? 0) >= ids.length - 1) return null;
  return stepTrack(ids, current, 1, opts);
}
