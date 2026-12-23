// Minimarket internet co-op relay PRUEBA. Free Workers + Durable Object.
// Queue pairs 2-4 strangers; private room code optional. Relay only:
// host phone remains gameplay authority. No accounts, no stored profiles.
const CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
const makeCode = () => Array.from({length:6},()=>CODE_CHARS[Math.floor(Math.random()*CODE_CHARS.length)]).join("");
const json = (o,s=200)=>new Response(JSON.stringify(o),{status:s,headers:{"content-type":"application/json"}});

export class RelayRoom {
  constructor(state){ this.state=state; this.peers=new Map(); this.nextPeer=1; this.queue=[]; }
  async fetch(req){
    const url=new URL(req.url);
    if(req.headers.get("Upgrade")!=="websocket") return json({ok:true,service:"minimarket-coop-relay-prueba",peers:this.peers.size});
    const pair=new WebSocketPair(); const client=pair[0], server=pair[1]; server.accept();
    const peer=this.nextPeer++;
    const info={peer,room:url.searchParams.get("room")||"",queue:url.pathname==="/queue",host:false};
    this.peers.set(server,info);
    server.addEventListener("message",ev=>{
      if(typeof ev.data!=="string"||ev.data.length>65536) return;
      let msg; try{msg=JSON.parse(ev.data)}catch{return}
      if(msg.t==="ping"){server.send(JSON.stringify({t:"pong",ts:msg.ts}));return}
      msg.from=peer;
      for(const [sock,other] of this.peers){
        if(sock!==server && other.room && other.room===info.room){
          try{sock.send(JSON.stringify(msg))}catch{}
        }
      }
    });
    const leave=()=>{
      this.peers.delete(server); this.queue=this.queue.filter(s=>s!==server);
      for(const [sock,other] of this.peers) if(other.room===info.room&&info.room){
        try{sock.send(JSON.stringify({t:"peer_left",peer}))}catch{}
      }
    };
    server.addEventListener("close",leave); server.addEventListener("error",leave);
    if(info.queue){
      this.queue.push(server);
      server.send(JSON.stringify({t:"queued",peer,waiting:this.queue.length}));
      if(this.queue.length>=2){
        const group=this.queue.splice(0,Math.min(4,this.queue.length));
        const room=makeCode();
        group.forEach((sock,i)=>{
          const inf=this.peers.get(sock); inf.room=room; inf.host=i===0; inf.queue=false;
          sock.send(JSON.stringify({t:"matched",peer:inf.peer,host:inf.host,room,players:group.length}));
        });
      }
    }else{
      const inRoom=[...this.peers.values()].filter(p=>p.room===info.room);
      if(inRoom.length>4){server.send(JSON.stringify({t:"error",reason:"room_full"}));server.close(1008,"room_full");}
      else{
        info.host=inRoom.length===1;
        server.send(JSON.stringify({t:"matched",peer,host:info.host,room:info.room,players:inRoom.length}));
        for(const [sock,other] of this.peers) if(sock!==server&&other.room===info.room){
          try{sock.send(JSON.stringify({t:"peer_joined",peer,players:inRoom.length}))}catch{}
        }
      }
    }
    return new Response(null,{status:101,webSocket:client});
  }
}
export default {
  async fetch(req,env){
    const url=new URL(req.url);
    if(url.pathname==="/health") return json({ok:true,service:"minimarket-coop-relay-prueba"});
    if(url.pathname==="/queue"){
      const id=env.RELAY.idFromName("find-match-queue");
      return env.RELAY.get(id).fetch(req);
    }
    const m=url.pathname.match(/^\/room\/([A-Z2-9]{6})$/);
    if(m){
      const id=env.RELAY.idFromName("room-"+m[1]);
      const u=new URL(req.url); u.searchParams.set("room",m[1]);
      return env.RELAY.get(id).fetch(new Request(u,req));
    }
    return json({ok:false,error:"not_found"},404);
  }
};
