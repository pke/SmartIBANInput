import {createApp} from 'vue'
import {IbanInput} from '../js/vue.js'
export function mount(host,onState){
  const app=createApp(IbanInput,{onState})
  app.mount(host)
  return ()=>app.unmount()
}
