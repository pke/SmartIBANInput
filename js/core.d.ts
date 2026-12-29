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
export function analyze(text: string, caret?: number): IbanState
