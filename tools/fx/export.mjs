// 用 TsubuNova 5.0.1（MIT，https://github.com/HarukiExplorer/TsubuNova）照我們的視角算 36 格。放在解壓後的 app 資料夾旁邊執行。
import {writeFileSync} from 'node:fs';
import {composeParts} from './app/TsubuNova-5.0.1-Node/web/parts.mjs';
import {flipbookFiles} from './app/TsubuNova-5.0.1-Node/lib/flipbook.mjs';
for(const id of process.argv.slice(2)){
  try{
    const project=composeParts([{id}],{name:id});
    const {data,manifest}=await flipbookFiles(project,{frames:36,tile:256,yaw:45,pitch:30,ortho:true});


    writeFileSync(`${id}.png`,data.get('Atlas.png'));
  }catch(e){console.log(id,e.message,e.stack.split('\n')[1])}
}
