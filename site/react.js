import {createElement} from 'react'
import {createRoot} from 'react-dom/client'
import {flushSync} from 'react-dom'
import {IbanInput} from '../js/react.js'
export function mount(host,onState){
  const root=createRoot(host)
  flushSync(()=>root.render(createElement(IbanInput,{onState})))
  return ()=>root.unmount()
}
