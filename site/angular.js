import '@angular/compiler'
import {createComponent,provideZonelessChangeDetection} from '@angular/core'
import {createApplication} from '@angular/platform-browser'
import {IbanInput} from '../js/angular.js'
export async function mount(host,onState){
  const app=await createApplication({providers:[provideZonelessChangeDetection()]})
  const ref=createComponent(IbanInput,{environmentInjector:app.injector})
  ref.instance.state.subscribe(onState)
  host.append(ref.location.nativeElement)
  ref.changeDetectorRef.detectChanges()
  return ()=>{ref.destroy();app.destroy()}
}
