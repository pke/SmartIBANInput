import masks from './masks.js'

export interface IbanState {
  status: 'format' | 'checksum' | 'incomplete' | 'valid'
  value: string
  formatted: string
  countries: string[]
  expectedLength: number
  allowed: string
  keyboard: 'alpha' | 'numeric' | 'alphanumeric' | null
  valid: boolean
}

const codes = Object.keys(masks)
const letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
const digits = '0123456789'
const allowed: Record<string,string> = {a: letters, n: digits, c: digits + letters}
const keyboard: Record<string,IbanState['keyboard']> = {a: 'alpha', n: 'numeric', c: 'alphanumeric'}

function checksum(value: string) {
  const check = Number(value.slice(2, 4))
  if (check < 2 || check > 98) return false
  let remainder = 0
  for (const ch of value.slice(4) + value.slice(0, 4)) {
    const n = parseInt(ch, 36)
    remainder = (remainder * (n < 10 ? 10 : 100) + n) % 97
  }
  return remainder === 1
}

export function analyze(text: string, caret?: number): IbanState {
  const full = analyzePrefix(text)
  if (full.status === 'format' || caret == null || !Number.isInteger(caret) || caret >= text.length) return full
  const hint = analyzePrefix(text.slice(0, Math.max(0,caret)))
  return {...full, allowed:hint.allowed, keyboard:hint.keyboard}
}

function analyzePrefix(text: string): IbanState {
  const invalid: IbanState = {status:'format', valid:false, value:'', formatted:'', countries:[],
    expectedLength:0, allowed:'', keyboard:null}
  if (typeof text !== 'string' || /[^a-zA-Z0-9 \u00a0]/.test(text)) return invalid
  const value = text.replace(/[ \u00a0]/g, '').toUpperCase()
  const n = value.length
  if (n < 2) {
    const countries = codes.filter(c => c.startsWith(value))
    if (!countries.length) return invalid
    return {...invalid, status:'incomplete', value, formatted:value, countries, keyboard:'alpha',
      allowed:[...new Set(countries.map(c => c[n]))].join('')}
  }
  const code = value.slice(0, 2)
  const mask = masks[code]
  if (!mask || n > mask.length) return invalid
  for (let i=2; i<n; i++) if (!allowed[mask[i]].includes(value[i])) return invalid
  const valid = n === mask.length && checksum(value)
  return {value, formatted:value.match(/.{1,4}/g)!.join(' '), countries:[code],
    status:n < mask.length ? 'incomplete' : valid ? 'valid' : 'checksum', valid,
    expectedLength:mask.length, allowed:allowed[mask[n]] ?? '', keyboard:keyboard[mask[n]] ?? null}
}
