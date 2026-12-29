import {analyze} from './core.js'

import type {IbanState} from './core.js'
type SelectionRange = {start:number, end:number}
type EditResult = {state:IbanState, selection:SelectionRange}

// A deletion can leave a digit in a bank-letter slot. Keep this editor-only
// draft invalid and use the prefix at the caret for keyboard guidance.
export function moveSelection(state: IbanState, caret: number): IbanState {
  if (state.status !== 'format') return analyze(state.formatted,caret)
  const {allowed,keyboard} = analyze(state.formatted.slice(0,caret))
  return {...state,allowed,keyboard}
}

// Input offsets refer to the displayed text. Map through compact positions so
// reflowing separators to the right of the caret cannot move it.
function position(text: string, index: number) {
  const count = text.slice(0,index).replace(/[ \u00a0]/g,'').length
  return count + Math.floor(Math.max(0,count-1)/4)
}

export function regroup(previous: IbanState, draft: string, range: SelectionRange, before?: SelectionRange, type?: string): EditResult {
  const old = previous.formatted
  let {start,end} = range
  // Native editors can erase just the space. Delete the adjacent character
  // in the original direction instead of putting the separator straight back.
  if (old.length === draft.length + 1 && old[start] === ' ' &&
      old.slice(0,start) + old.slice(start+1) === draft &&
      (!before || before.start === before.end)) {
    if (type === 'deleteContentBackward') {
      draft = draft.slice(0,start-1) + draft.slice(start)
      end = --start
    } else if (type === 'deleteContentForward') {
      draft = draft.slice(0,start) + draft.slice(start+1)
    }
  }
  const state = analyze(draft,start)
  if (state.status === 'format') {
    if (type === 'insertFromPaste' || type === 'insertFromDrop') {
      return {state:analyze(''), selection:{start:0,end:0}}
    }
    const removed = old.length - draft.length
    if (removed > 0 && old.slice(0,start)+old.slice(start+removed) === draft) {
      const value = draft.replace(/ /g,'')
      const formatted = value.match(/.{1,4}/g)?.join(' ') ?? ''
      const caret = position(draft,start)
      return {state:moveSelection({...state,value,formatted},caret),selection:{start:caret,end:caret}}
    }
    const offset = Math.max(0, Math.min(old.length, start + old.length - draft.length))
    return {state:previous, selection:before ?? {start:offset,end:offset}}
  }
  return {state, selection:{start:position(draft,start),end:position(draft,end)}}
}

// React Native reports the new string separately from the selection event.
export function nativeEdit(state: IbanState,text: string,before: SelectionRange): EditResult {
  const old = state.formatted
  const removed = old.length - text.length
  const single = removed === 1 && before.start === before.end
  const backward = single && before.start > 0 &&
    old.slice(0,before.start-1) + old.slice(before.start) === text
  const offset = Math.max(0,Math.min(text.length,
    single && !backward ? before.start : before.end-removed))
  const type = single ? (backward ? 'deleteContentBackward' : 'deleteContentForward') : ''
  return regroup(state,text,{start:offset,end:offset},before,type)
}
